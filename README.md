## Overview

GeneNet is a decentralized DNA data vault that allows users to securely store, manage, and control access to their genetic information on the blockchain. Built on the Stacks blockchain using Clarity smart contracts, GeneNet provides users with complete ownership and control over their genetic data while enabling secure sharing with authorized parties.

## Features

### Core Functionality
- **Secure Data Storage**: Store encrypted genetic data hashes on-chain
- **User Ownership**: Complete user control over their genetic information
- **Access Control**: Granular permissions for data sharing and access
- **Data Integrity**: Cryptographic verification of genetic data authenticity
- **Privacy Protection**: Zero-knowledge proofs for selective data disclosure

### Key Capabilities
- Register and store genetic data profiles
- Grant and revoke access permissions to researchers, healthcare providers, or family members
- Verify data integrity through cryptographic hashes
- Track data usage and access history
- Monetize genetic data through controlled sharing agreements

## Technical Architecture

### Smart Contract Features
- **Data Registry**: Central registry for genetic data profiles
- **Access Management**: Role-based access control system
- **Verification System**: Cryptographic data integrity verification
- **Usage Tracking**: Comprehensive audit logs for data access

### Security Model
- User-owned data with self-sovereign identity
- Encrypted data storage with on-chain metadata
- Multi-signature access controls for sensitive operations
- Time-locked permissions for temporary data sharing

## Contract Structure

The GeneNet system consists of a single main contract:

### `dna-vault.clar`
- Core genetic data registry functionality
- User registration and profile management
- Access control and permission management
- Data verification and integrity checking
- Usage tracking and audit logging

## Usage

### For Data Owners
1. Register your genetic profile
2. Upload encrypted genetic data
3. Set access permissions for different parties
4. Monitor data usage and access requests
5. Revoke access when needed

### For Data Consumers
1. Request access to specific genetic data
2. Provide proof of legitimate research/medical purpose
3. Access permitted data according to granted permissions
4. Comply with usage terms and conditions

## Data Privacy

GeneNet prioritizes user privacy through:
- Client-side encryption before blockchain storage
- Zero-knowledge proof systems for selective disclosure
- Granular permission controls
- Automatic permission expiration
- Complete user control over data deletion

## Getting Started

1. Install Clarinet: `curl -fsSL https://clarinet.sh | sh`
2. Clone this repository
3. Run `clarinet check` to verify contracts
4. Deploy to testnet for testing
5. Integrate with your application

## Development

### Prerequisites
- Clarinet CLI
- Node.js and npm
- Stacks wallet for testing

### Testing
```bash
clarinet test
```

### Deployment
```bash
clarinet deploy --testnet
```

## License

MIT License - See LICENSE file for details

## Contributing

We welcome contributions to improve GeneNet. Please follow our contribution guidelines and submit pull requests for review.

## Disclaimer

This system is for educational and research purposes. Always consult with legal and medical professionals before storing sensitive genetic information on any blockchain system.