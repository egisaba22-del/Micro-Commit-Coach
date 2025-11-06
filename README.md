# Micro-Commit-Coach

A blockchain-powered commitment system that encourages tiny daily commits to large goals through smart contract automation.

## Overview

Micro-Commit-Coach is a decentralized application built on the Stacks blockchain using Clarity smart contracts. The system is designed to help users break down ambitious goals into manageable micro-tasks and maintain momentum through positive reinforcement mechanisms.

## Core Philosophy

The application operates on the principle that consistent small actions compound into significant achievements. By automating goal decomposition and providing immediate feedback, Micro-Commit-Coach removes psychological barriers to starting and maintains motivation through each step.

## Smart Contracts

### granular-goal-slicer

Auto-splits big tasks into chunks that can be completed in under 15 minutes. This contract:
- Accepts high-level goals and target timelines
- Generates structured micro-tasks with clear completion criteria
- Tracks task dependencies and progression
- Ensures atomic, verifiable completion states
- Maintains immutable records of goal decomposition

### celebration-haptics

Delivers positive feedback on each micro-commit. This contract:
- Records completion events on-chain
- Calculates streak metrics and momentum indicators
- Issues achievement tokens for milestone completions
- Provides verifiable proof of consistent progress
- Enables social accountability through public progress tracking

## Technical Architecture

**Blockchain**: Stacks  
**Smart Contract Language**: Clarity  
**Development Framework**: Clarinet

### Design Principles

- **Simplicity**: Each contract focuses on a single, well-defined responsibility
- **Transparency**: All goal tracking and rewards are publicly verifiable
- **Immutability**: Historical progress cannot be altered, ensuring authentic tracking
- **No External Dependencies**: Contracts operate independently without cross-contract calls

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)
- Stacks wallet for deployment

### Installation

```bash
# Clone the repository
git clone https://github.com/egisaba22-del/Micro-Commit-Coach.git
cd Micro-Commit-Coach

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

## Usage

### Splitting Goals

Interact with the `granular-goal-slicer` contract to decompose large objectives:

1. Define your high-level goal
2. Specify target completion timeframe
3. Contract generates micro-tasks automatically
4. Each task is timestamped and tracked on-chain

### Tracking Progress

The `celebration-haptics` contract automatically:

1. Records each completed micro-task
2. Updates streak counters
3. Issues celebration events
4. Calculates momentum metrics

## Development

### Project Structure

```
Micro-Commit-Coach/
├── contracts/
│   ├── granular-goal-slicer.clar
│   └── celebration-haptics.clar
├── tests/
│   ├── granular-goal-slicer.test.ts
│   └── celebration-haptics.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

### Testing

```bash
# Syntax validation
clarinet check

# Run test suite
clarinet test

# Interactive console
clarinet console
```

## Use Cases

- **Developers**: Break down large features into daily shipping targets
- **Researchers**: Maintain consistent progress on long-term projects
- **Writers**: Track daily writing commitments with verifiable proof
- **Students**: Structure learning goals into digestible study sessions
- **Teams**: Coordinate distributed work with transparent progress tracking

## Roadmap

- [ ] Core contract deployment
- [ ] Web interface for goal management
- [ ] Mobile notifications for task reminders
- [ ] Social features for accountability partnerships
- [ ] Integration with productivity tools
- [ ] Achievement NFTs for milestone completions

## Contributing

Contributions welcome! Please open an issue or submit a pull request.

## License

MIT License - See LICENSE file for details

## Contact

GitHub: [@egisaba22-del](https://github.com/egisaba22-del)

---

Built with ❤️ on the Stacks blockchain
