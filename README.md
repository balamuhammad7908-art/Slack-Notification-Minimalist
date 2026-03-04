# Slack Notification Minimalist

A smart contract system for achieving inbox zero through intelligent channel management and thread monitoring on the Stacks blockchain.

## Overview

Slack Notification Minimalist is a decentralized application built with Clarity smart contracts that helps users manage their Slack notifications more effectively. The system evaluates channel relevance and detects when previously abandoned threads become important, enabling users to maintain focus without missing critical updates.

## Features

### Channel Relevance Evaluator
- **Channel Scoring System**: Assigns relevance scores to channels based on activity patterns
- **Career Impact Assessment**: Determines which channels can be safely muted
- **Dynamic Threshold Management**: Adjusts muting thresholds based on user preferences
- **Channel Metadata Tracking**: Stores channel names, descriptions, and activity metrics

### Thread Resurrection Detector
- **Thread Monitoring**: Tracks conversations that users have previously abandoned
- **Alert System**: Notifies users when abandoned threads gain sudden importance
- **Activity Spike Detection**: Identifies unusual engagement patterns in threads
- **User Thread History**: Maintains records of user interactions with threads

## Architecture

The system consists of two primary smart contracts:

1. **channel-relevance-evaluator.clar**: Manages channel evaluation and muting recommendations
2. **thread-resurrection-detector.clar**: Monitors thread activity and triggers alerts

Both contracts operate independently without cross-contract calls, ensuring modularity and simplicity.

## Contract Details

### Channel Relevance Evaluator

**Key Functions:**
- `register-channel`: Add new channels to the evaluation system
- `update-channel-score`: Modify relevance scores based on activity
- `set-mute-threshold`: Configure personal muting preferences
- `evaluate-channel`: Determine if a channel should be muted
- `get-channel-info`: Retrieve channel metadata and scores

**Data Structures:**
- Channel registry with names, descriptions, and scores
- User-specific mute thresholds
- Activity tracking maps

### Thread Resurrection Detector

**Key Functions:**
- `register-thread`: Add threads to the monitoring system
- `abandon-thread`: Mark a thread as abandoned by a user
- `update-thread-activity`: Record new activity in threads
- `check-resurrection`: Evaluate if an abandoned thread requires attention
- `get-thread-status`: Retrieve thread information and alert status

**Data Structures:**
- Thread metadata (creator, timestamps, activity counts)
- User abandonment records
- Activity spike thresholds
- Alert status tracking

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Basic understanding of Clarity smart contracts
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/balamuhammad7908-art/Slack-Notification-Minimalist.git

# Navigate to project directory
cd Slack-Notification-Minimalist

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Development

```bash
# Create new contract
clarinet contract new <contract-name>

# Open Clarinet console
clarinet console

# Deploy to testnet
clarinet deploy --testnet
```

## Usage Examples

### Evaluating Channels

```clarity
;; Register a new channel
(contract-call? .channel-relevance-evaluator register-channel 
  u1 
  "general-announcements" 
  "Company-wide announcements")

;; Update channel score based on activity
(contract-call? .channel-relevance-evaluator update-channel-score u1 u75)

;; Check if channel should be muted
(contract-call? .channel-relevance-evaluator evaluate-channel u1)
```

### Monitoring Threads

```clarity
;; Register a thread
(contract-call? .thread-resurrection-detector register-thread 
  u1 
  u101 
  "Project deadline discussion")

;; Abandon a thread
(contract-call? .thread-resurrection-detector abandon-thread u1)

;; Update thread activity
(contract-call? .thread-resurrection-detector update-thread-activity u1 u5)

;; Check if thread needs attention
(contract-call? .thread-resurrection-detector check-resurrection u1)
```

## Configuration

### Clarinet.toml

The project configuration includes contract definitions and network settings:

```toml
[project]
name = "Slack-Notification-Minimalist"
description = "Smart contracts for Slack notification management"
```

### Package.json

Test configuration and dependencies are managed through npm:

```json
{
  "name": "slack-notification-minimalist",
  "type": "module",
  "devDependencies": {
    "@hirosystems/clarinet-sdk": "latest",
    "vitest": "latest"
  }
}
```

## Testing

The project includes comprehensive test suites:

```bash
# Run all tests
npm test

# Run specific test file
npm test channel-relevance-evaluator.test.ts

# Check contract syntax
clarinet check
```

## Security Considerations

- All contracts use principal-based access control
- State changes are validated before execution
- No cross-contract dependencies reduce attack surface
- Read-only functions for safe data retrieval

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet check`
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Contact

Project maintained by balamuhammad7908-art

GitHub: [@balamuhammad7908-art](https://github.com/balamuhammad7908-art)

## Acknowledgments

- Built with Clarinet and Clarity
- Deployed on Stacks blockchain
- Inspired by the need for better notification management

## Resources

- [Clarity Language Reference](https://docs.stacks.co/clarity)
- [Clarinet Documentation](https://docs.hiro.so/clarinet)
- [Stacks Blockchain](https://www.stacks.co/)
