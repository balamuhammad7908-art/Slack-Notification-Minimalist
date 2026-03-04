;; title: channel-relevance-evaluator
;; version: 1.0.0
;; summary: Evaluates Slack channel relevance to determine muting strategies
;; description: This contract manages channel evaluation, scoring, and muting recommendations
;;              based on activity patterns and user-defined thresholds. It helps users
;;              achieve inbox zero by identifying channels that can be safely ignored.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-channel-not-found (err u101))
(define-constant err-channel-exists (err u102))
(define-constant err-invalid-score (err u103))
(define-constant err-invalid-threshold (err u104))
(define-constant err-unauthorized (err u105))

(define-constant default-mute-threshold u50)
(define-constant max-score u100)
(define-constant min-score u0)

;; Data Variables
(define-data-var total-channels uint u0)
(define-data-var global-mute-threshold uint default-mute-threshold)

;; Data Maps

;; Channel registry storing metadata and scores
(define-map channels
  { channel-id: uint }
  {
    name: (string-ascii 64),
    description: (string-ascii 256),
    relevance-score: uint,
    created-at: uint,
    last-updated: uint,
    creator: principal,
    total-activity: uint,
    is-active: bool
  }
)

;; User-specific mute thresholds
(define-map user-thresholds
  { user: principal }
  { threshold: uint }
)

;; Channel evaluation history
(define-map evaluation-history
  { channel-id: uint, evaluator: principal }
  {
    last-evaluation: uint,
    evaluation-count: uint,
    recommendation: (string-ascii 32)
  }
)

;; Channel activity tracking
(define-map channel-activity
  { channel-id: uint }
  {
    daily-messages: uint,
    weekly-messages: uint,
    monthly-messages: uint,
    unique-participants: uint
  }
)

;; Public Functions

;; Register a new channel in the evaluation system
(define-public (register-channel (channel-id uint) (name (string-ascii 64)) (description (string-ascii 256)))
  (let
    (
      (channel-exists (is-some (map-get? channels { channel-id: channel-id })))
    )
    (asserts! (not channel-exists) err-channel-exists)
    (map-set channels
      { channel-id: channel-id }
      {
        name: name,
        description: description,
        relevance-score: u50,
        created-at: stacks-block-height,
        last-updated: stacks-block-height,
        creator: tx-sender,
        total-activity: u0,
        is-active: true
      }
    )
    (map-set channel-activity
      { channel-id: channel-id }
      {
        daily-messages: u0,
        weekly-messages: u0,
        monthly-messages: u0,
        unique-participants: u0
      }
    )
    (var-set total-channels (+ (var-get total-channels) u1))
    (ok channel-id)
  )
)

;; Update channel relevance score
(define-public (update-channel-score (channel-id uint) (new-score uint))
  (let
    (
      (channel (unwrap! (map-get? channels { channel-id: channel-id }) err-channel-not-found))
    )
    (asserts! (and (>= new-score min-score) (<= new-score max-score)) err-invalid-score)
    (map-set channels
      { channel-id: channel-id }
      (merge channel {
        relevance-score: new-score,
        last-updated: stacks-block-height
      })
    )
    (ok true)
  )
)

;; Set user-specific mute threshold
(define-public (set-mute-threshold (threshold uint))
  (begin
    (asserts! (and (>= threshold min-score) (<= threshold max-score)) err-invalid-threshold)
    (map-set user-thresholds
      { user: tx-sender }
      { threshold: threshold }
    )
    (ok true)
  )
)

;; Evaluate if a channel should be muted
(define-public (evaluate-channel (channel-id uint))
  (let
    (
      (channel (unwrap! (map-get? channels { channel-id: channel-id }) err-channel-not-found))
      (user-threshold (default-to 
        (var-get global-mute-threshold)
        (get threshold (map-get? user-thresholds { user: tx-sender }))
      ))
      (score (get relevance-score channel))
      (recommendation (if (< score user-threshold) "mute" "keep"))
      (eval-history (default-to
        { last-evaluation: u0, evaluation-count: u0, recommendation: "" }
        (map-get? evaluation-history { channel-id: channel-id, evaluator: tx-sender })
      ))
    )
    (map-set evaluation-history
      { channel-id: channel-id, evaluator: tx-sender }
      {
        last-evaluation: stacks-block-height,
        evaluation-count: (+ (get evaluation-count eval-history) u1),
        recommendation: recommendation
      }
    )
    (ok { should-mute: (< score user-threshold), score: score, threshold: user-threshold })
  )
)

;; Update channel activity metrics
(define-public (update-activity (channel-id uint) (daily uint) (weekly uint) (monthly uint) (participants uint))
  (let
    (
      (channel (unwrap! (map-get? channels { channel-id: channel-id }) err-channel-not-found))
    )
    (map-set channel-activity
      { channel-id: channel-id }
      {
        daily-messages: daily,
        weekly-messages: weekly,
        monthly-messages: monthly,
        unique-participants: participants
      }
    )
    (map-set channels
      { channel-id: channel-id }
      (merge channel { total-activity: (+ (get total-activity channel) daily) })
    )
    (ok true)
  )
)

;; Deactivate a channel
(define-public (deactivate-channel (channel-id uint))
  (let
    (
      (channel (unwrap! (map-get? channels { channel-id: channel-id }) err-channel-not-found))
    )
    (asserts! (is-eq tx-sender (get creator channel)) err-unauthorized)
    (map-set channels
      { channel-id: channel-id }
      (merge channel { is-active: false, last-updated: stacks-block-height })
    )
    (ok true)
  )
)

;; Read-Only Functions

;; Get channel information
(define-read-only (get-channel-info (channel-id uint))
  (ok (unwrap! (map-get? channels { channel-id: channel-id }) err-channel-not-found))
)

;; Get channel activity
(define-read-only (get-channel-activity (channel-id uint))
  (ok (unwrap! (map-get? channel-activity { channel-id: channel-id }) err-channel-not-found))
)

;; Get user's mute threshold
(define-read-only (get-user-threshold (user principal))
  (ok (default-to 
    (var-get global-mute-threshold)
    (get threshold (map-get? user-thresholds { user: user }))
  ))
)

;; Get evaluation history
(define-read-only (get-evaluation-history (channel-id uint) (evaluator principal))
  (ok (map-get? evaluation-history { channel-id: channel-id, evaluator: evaluator }))
)

;; Get total channels count
(define-read-only (get-total-channels)
  (ok (var-get total-channels))
)

;; Check if channel is active
(define-read-only (is-channel-active (channel-id uint))
  (ok (get is-active (unwrap! (map-get? channels { channel-id: channel-id }) err-channel-not-found)))
)

;; Get global mute threshold
(define-read-only (get-global-threshold)
  (ok (var-get global-mute-threshold))
)

