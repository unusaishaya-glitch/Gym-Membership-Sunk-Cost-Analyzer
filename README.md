# Gym Membership Sunk Cost Analyzer

A blockchain-based accountability system that tracks your gym attendance, calculates your actual cost-per-visit, and quantifies the "shame multiplier coefficient" of your fitness journey.

## Overview

The Gym Membership Sunk Cost Analyzer is a Clarity smart contract system designed to help gym members face the harsh reality of their workout habits. By tracking your initial enthusiasm versus actual attendance, this system provides transparent, immutable evidence of your fitness commitment (or lack thereof).

## Features

### 🎯 Core Functionality

- **Cost-Per-Visit Calculator**: Accurately calculates how much each gym visit actually costs based on membership fees and attendance
- **Motivation Timeline Reconstruction**: Maps the predictable decline from "New Year, New Me" optimism to "maybe next Monday" reality
- **Excuse Authentication**: Validates and rates the believability of workout cancellation reasons
- **Shame Multiplier Coefficient**: Quantifies the embarrassment factor based on the gap between promised and actual attendance

## Smart Contracts

### 1. Motivation Timeline Reconstructor

Maps your fitness journey through various stages of motivation decline:

- **Initial Enthusiasm Phase**: First 2 weeks of perfect attendance
- **Honeymoon Decay**: Weeks 3-6 where attendance starts slipping
- **Reality Check**: Months 2-3 where excuses become creative
- **Abandonment Stage**: When the membership card becomes a wallet decoration

**Key Functions:**
- Record initial commitment date and enthusiasm level
- Track attendance patterns over time
- Identify motivation decay inflection points
- Generate timeline visualization of commitment vs. reality

### 2. Excuse Authenticity Validator

An on-chain truth detector for gym cancellation reasons:

- **Believability Scoring**: Rates excuses on a scale from "legitimate" to "please try harder"
- **Excuse Categories**: Work emergency, illness, weather, "just not feeling it"
- **Historical Pattern Analysis**: Tracks frequency of each excuse type
- **Credibility Decay**: Reduces believability score for repeated excuse patterns

**Key Functions:**
- Submit excuse with category and description
- Calculate authenticity score based on timing and frequency
- Track most-used excuses
- Flag suspicious patterns (e.g., "sick" every Monday)

## Technical Architecture

### Data Structures

**Member Profile:**
```clarity
{
  member-id: principal,
  membership-fee: uint,
  start-date: uint,
  total-visits: uint,
  promised-visits: uint,
  cost-per-visit: uint,
  shame-coefficient: uint
}
```

**Motivation Record:**
```clarity
{
  timestamp: uint,
  enthusiasm-level: uint,
  phase: (string-ascii 50),
  visits-this-week: uint
}
```

**Excuse Entry:**
```clarity
{
  excuse-id: uint,
  member: principal,
  category: (string-ascii 50),
  description: (string-ascii 200),
  believability-score: uint,
  timestamp: uint
}
```

## Usage

### For Gym Members

1. **Register**: Initialize your profile with membership details and initial commitment level
2. **Log Visits**: Record each gym visit (if you actually go)
3. **Submit Excuses**: When you skip, at least be honest about why
4. **View Analytics**: Face the mathematical truth of your fitness journey

### For Gym Owners

- Track actual facility usage vs. paid memberships
- Identify peak "abandonment season" (typically mid-February)
- Calculate revenue from members who pay but don't attend

## Metrics & Analytics

- **True Cost Per Visit**: Membership fee ÷ actual visits (often surprisingly high)
- **Enthusiasm Decay Rate**: Rate of motivation decline over time
- **Excuse Diversity Score**: Creativity points for variety in cancellation reasons
- **Shame Multiplier**: (Promised visits - actual visits) × cost per missed visit

## Installation

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity development tool
- Stacks wallet for deployment

### Setup

```bash
# Clone the repository
git clone https://github.com/unusaishaya-glitch/Gym-Membership-Sunk-Cost-Analyzer.git

# Navigate to project directory
cd Gym-Membership-Sunk-Cost-Analyzer

# Check contracts
clarinet check

# Run tests
clarinet test
```

## Development

### Project Structure

```
Gym-Membership-Sunk-Cost-Analyzer/
├── contracts/
│   ├── motivation-timeline-reconstructor.clar
│   └── excuse-authenticity-validator.clar
├── tests/
│   ├── motivation-timeline-reconstructor_test.ts
│   └── excuse-authenticity-validator_test.ts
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
clarinet test
```

### Deployment

```bash
# Deploy to devnet
clarinet deploy --devnet

# Deploy to testnet
clarinet deploy --testnet
```

## Contributing

Contributions welcome! Whether you want to add new excuse categories or improve the shame coefficient algorithm, feel free to submit a PR.

## License

MIT License - Because transparency about gym attendance should be open source.

## Disclaimer

This smart contract cannot actually make you go to the gym. It can only make you feel bad about not going, but on the blockchain.

## Acknowledgments

- Inspired by millions of unused gym memberships worldwide
- Dedicated to everyone who has ever said "I'll definitely go tomorrow"
- Special thanks to the "New Year, New Me" crowd for predictable patterns

---

**Remember**: The blockchain never forgets your broken fitness promises. 🏋️‍♂️📊
