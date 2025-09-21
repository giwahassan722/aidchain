# AidChain - NGO Aid Distribution System

## Overview

AidChain is a blockchain-based NGO aid distribution system built on the Stacks blockchain using Clarity smart contracts. The system provides complete donor-to-beneficiary traceability, ensuring transparency and accountability in humanitarian aid distribution.

## Features

### 🎯 Core Functionality
- **Donation Management**: Secure donation tracking from donors to NGO
- **Aid Distribution**: Transparent distribution of aid to beneficiaries
- **Full Traceability**: Complete audit trail from donation to final recipient
- **Beneficiary Verification**: Secure beneficiary registration and verification
- **Distribution Tracking**: Real-time tracking of aid package status

### 🔐 Security & Transparency
- Immutable donation records
- Cryptographic verification of all transactions
- Public audit trail for complete transparency
- Tamper-proof beneficiary verification

## System Architecture

The AidChain system consists of two main smart contracts:

### 1. Aid Registry Contract (`aid-registry.clar`)
- Manages donation records
- Tracks aid packages
- Maintains beneficiary registry
- Provides distribution status updates

### 2. Distribution Tracker Contract (`distribution-tracker.clar`)
- Handles aid package distribution
- Tracks delivery confirmations
- Manages distribution events
- Provides real-time status updates

## Smart Contract Features

### Data Structures
- **Donations**: Records donor information, amount, and purpose
- **Aid Packages**: Tracks aid package details and current status
- **Beneficiaries**: Maintains verified beneficiary information
- **Distribution Events**: Logs all distribution activities

### Key Functions
- `register-donation`: Record new donations
- `create-aid-package`: Create aid packages from donations
- `register-beneficiary`: Add verified beneficiaries
- `distribute-aid`: Distribute aid to beneficiaries
- `track-distribution`: Monitor distribution status
- `verify-delivery`: Confirm successful delivery

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) - Stacks smart contract development tool
- Node.js (for testing)
- Git

### Installation

1. Clone the repository:
```bash
git clone https://github.com/[username]/aidchain.git
cd aidchain
```

2. Install dependencies:
```bash
npm install
```

3. Check contract syntax:
```bash
clarinet check
```

4. Run tests:
```bash
npm test
```

## Usage

### For NGOs
1. Register as an authorized NGO operator
2. Record incoming donations
3. Create aid packages from available funds
4. Register verified beneficiaries
5. Distribute aid packages
6. Track distribution status

### For Donors
1. Make donations to the NGO
2. Track donation usage
3. Verify aid distribution to beneficiaries
4. Access complete audit trail

### For Beneficiaries
1. Complete verification process
2. Receive aid packages
3. Confirm delivery
4. Provide feedback

## Development

### Project Structure
```
aidchain/
├── contracts/          # Clarity smart contracts
│   ├── aid-registry.clar
│   └── distribution-tracker.clar
├── tests/             # Contract tests
├── settings/          # Network configurations
├── Clarinet.toml      # Project configuration
├── package.json       # Node.js dependencies
└── README.md          # This file
```

### Running Tests
```bash
# Check contract syntax
clarinet check

# Run all tests
npm test

# Run specific test
clarinet test tests/aid-registry_test.ts
```

### Deployment
1. Configure network settings in `settings/`
2. Deploy contracts using Clarinet
3. Verify deployment on Stacks Explorer

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Add tests for new functionality
5. Run tests and ensure they pass
6. Submit a pull request

## Security Considerations

- All donations are tracked on-chain for transparency
- Beneficiary data is handled with privacy considerations
- Distribution events are immutably recorded
- Access controls prevent unauthorized operations

## License

This project is open source and available under the [MIT License](LICENSE).

## Support

For questions, issues, or contributions:
- Create an issue on GitHub
- Contact the development team
- Check documentation and examples

## Roadmap

- [ ] Enhanced beneficiary privacy features
- [ ] Multi-signature donation approval
- [ ] Integration with external verification services
- [ ] Mobile app for beneficiaries
- [ ] Advanced reporting and analytics

---

**Built with ❤️ for humanitarian transparency and accountability**
