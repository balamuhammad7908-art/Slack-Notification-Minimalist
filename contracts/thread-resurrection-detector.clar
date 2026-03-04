;; title: thread-resurrection-detector
;; version: 1.0.0
;; summary: Monitors and alerts when abandoned threads become important
;; description: This contract tracks conversation threads that users have abandoned,
;;              detecting when these threads experience sudden activity spikes that
;;              warrant user attention. Helps prevent missing critical updates.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-thread-not-found (err u201))
(define-constant err-thread-exists (err u202))
(define-constant err-not-abandoned (err u203))
(define-constant err-already-abandoned (err u204))
(define-constant err-unauthorized (err u205))
(define-constant err-invalid-threshold (err u206))

(define-constant default-activity-threshold u10)
(define-constant max-thread-title-length u128)
(define-constant resurrection-multiplier u3)

;; Data Variables
(define-data-var total-threads uint u0)
(define-data-var total-alerts uint u0)
(define-data-var global-activity-threshold uint default-activity-threshold)

;; Data Maps

;; Thread registry
(define-map threads
  { thread-id: uint }
  {
    channel-id: uint,
    title: (string-ascii 128),
    creator: principal,
    created-at: uint,
    last-activity: uint,
    total-messages: uint,
    total-participants: uint,
    is-active: bool
  }
)

;; User thread abandonment tracking
(define-map user-abandonments
  { thread-id: uint, user: principal }
  {
    abandoned-at: uint,
    last-seen-message-count: uint,
    abandonment-reason: (string-ascii 64),
    is-abandoned: bool
  }
)

;; Activity spike detection
(define-map thread-activity-spikes
  { thread-id: uint }
  {
    spike-detected-at: uint,
    messages-since-spike: uint,
    new-participants: uint,
    spike-intensity: uint
  }
)

;; Alert tracking
(define-map user-alerts
  { thread-id: uint, user: principal }
  {
    alert-triggered: bool,
    alert-time: uint,
    messages-at-alert: uint,
    alert-acknowledged: bool
  }
)

;; User-specific activity thresholds
(define-map user-activity-thresholds
  { user: principal }
  { threshold: uint }
)

;; Thread engagement metrics
(define-map thread-metrics
  { thread-id: uint }
  {
    daily-messages: uint,
    weekly-messages: uint,
    peak-activity: uint,
    average-response-time: uint
  }
)

;; Public Functions

;; Register a new thread
(define-public (register-thread (thread-id uint) (channel-id uint) (title (string-ascii 128)))
  (let
    (
      (thread-exists (is-some (map-get? threads { thread-id: thread-id })))
    )
    (asserts! (not thread-exists) err-thread-exists)
    (map-set threads
      { thread-id: thread-id }
      {
        channel-id: channel-id,
        title: title,
        creator: tx-sender,
        created-at: stacks-block-height,
        last-activity: stacks-block-height,
        total-messages: u0,
        total-participants: u0,
        is-active: true
      }
    )
    (map-set thread-metrics
      { thread-id: thread-id }
      {
        daily-messages: u0,
        weekly-messages: u0,
        peak-activity: u0,
        average-response-time: u0
      }
    )
    (var-set total-threads (+ (var-get total-threads) u1))
    (ok thread-id)
  )
)

;; Abandon a thread
(define-public (abandon-thread (thread-id uint) (reason (string-ascii 64)))
  (let
    (
      (thread (unwrap! (map-get? threads { thread-id: thread-id }) err-thread-not-found))
      (existing-abandonment (map-get? user-abandonments { thread-id: thread-id, user: tx-sender }))
    )
    (asserts! 
      (or 
        (is-none existing-abandonment)
        (not (get is-abandoned (unwrap-panic existing-abandonment)))
      )
      err-already-abandoned
    )
    (map-set user-abandonments
      { thread-id: thread-id, user: tx-sender }
      {
        abandoned-at: stacks-block-height,
        last-seen-message-count: (get total-messages thread),
        abandonment-reason: reason,
        is-abandoned: true
      }
    )
    (ok true)
  )
)

;; Update thread activity
(define-public (update-thread-activity (thread-id uint) (new-messages uint))
  (let
    (
      (thread (unwrap! (map-get? threads { thread-id: thread-id }) err-thread-not-found))
      (current-messages (get total-messages thread))
      (updated-messages (+ current-messages new-messages))
    )
    (map-set threads
      { thread-id: thread-id }
      (merge thread {
        total-messages: updated-messages,
        last-activity: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Check for thread resurrection
(define-public (check-resurrection (thread-id uint))
  (let
    (
      (thread (unwrap! (map-get? threads { thread-id: thread-id }) err-thread-not-found))
      (abandonment (unwrap! 
        (map-get? user-abandonments { thread-id: thread-id, user: tx-sender })
        err-not-abandoned
      ))
      (messages-since-abandon (- (get total-messages thread) (get last-seen-message-count abandonment)))
      (user-threshold (default-to
        (var-get global-activity-threshold)
        (get threshold (map-get? user-activity-thresholds { user: tx-sender }))
      ))
      (should-alert (>= messages-since-abandon user-threshold))
    )
    (if should-alert
      (begin
        (map-set user-alerts
          { thread-id: thread-id, user: tx-sender }
          {
            alert-triggered: true,
            alert-time: stacks-block-height,
            messages-at-alert: (get total-messages thread),
            alert-acknowledged: false
          }
        )
        (var-set total-alerts (+ (var-get total-alerts) u1))
        (ok { alert: true, messages-since: messages-since-abandon, threshold: user-threshold })
      )
      (ok { alert: false, messages-since: messages-since-abandon, threshold: user-threshold })
    )
  )
)

;; Acknowledge an alert
(define-public (acknowledge-alert (thread-id uint))
  (let
    (
      (alert (unwrap! 
        (map-get? user-alerts { thread-id: thread-id, user: tx-sender })
        err-thread-not-found
      ))
    )
    (map-set user-alerts
      { thread-id: thread-id, user: tx-sender }
      (merge alert { alert-acknowledged: true })
    )
    (ok true)
  )
)

;; Re-engage with thread
(define-public (reengage-thread (thread-id uint))
  (let
    (
      (thread (unwrap! (map-get? threads { thread-id: thread-id }) err-thread-not-found))
      (abandonment (unwrap! 
        (map-get? user-abandonments { thread-id: thread-id, user: tx-sender })
        err-not-abandoned
      ))
    )
    (map-set user-abandonments
      { thread-id: thread-id, user: tx-sender }
      (merge abandonment { is-abandoned: false })
    )
    (ok true)
  )
)

;; Set activity threshold
(define-public (set-activity-threshold (threshold uint))
  (begin
    (asserts! (> threshold u0) err-invalid-threshold)
    (map-set user-activity-thresholds
      { user: tx-sender }
      { threshold: threshold }
    )
    (ok true)
  )
)

;; Update thread metrics
(define-public (update-thread-metrics (thread-id uint) (daily uint) (weekly uint) (peak uint))
  (let
    (
      (thread (unwrap! (map-get? threads { thread-id: thread-id }) err-thread-not-found))
    )
    (map-set thread-metrics
      { thread-id: thread-id }
      {
        daily-messages: daily,
        weekly-messages: weekly,
        peak-activity: peak,
        average-response-time: u0
      }
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get thread information
(define-read-only (get-thread-info (thread-id uint))
  (ok (unwrap! (map-get? threads { thread-id: thread-id }) err-thread-not-found))
)

;; Get abandonment status
(define-read-only (get-abandonment-status (thread-id uint) (user principal))
  (ok (map-get? user-abandonments { thread-id: thread-id, user: user }))
)

;; Get alert status
(define-read-only (get-alert-status (thread-id uint) (user principal))
  (ok (map-get? user-alerts { thread-id: thread-id, user: user }))
)

;; Check if user abandoned thread
(define-read-only (is-thread-abandoned (thread-id uint) (user principal))
  (ok (default-to false
    (get is-abandoned (map-get? user-abandonments { thread-id: thread-id, user: user }))
  ))
)

;; Get thread metrics
(define-read-only (get-thread-metrics (thread-id uint))
  (ok (map-get? thread-metrics { thread-id: thread-id }))
)

;; Get user activity threshold
(define-read-only (get-user-activity-threshold (user principal))
  (ok (default-to
    (var-get global-activity-threshold)
    (get threshold (map-get? user-activity-thresholds { user: user }))
  ))
)

;; Get total threads
(define-read-only (get-total-threads)
  (ok (var-get total-threads))
)

;; Get total alerts
(define-read-only (get-total-alerts)
  (ok (var-get total-alerts))
)

