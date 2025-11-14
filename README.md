# Student Project IP Registry

A decentralized blockchain-based system that registers and timestamps student projects to protect ownership and intellectual property rights.

## Overview

The Student Project IP Registry provides a transparent, immutable, and decentralized solution for students to register their academic projects, establish proof of ownership, and resolve disputes regarding intellectual property rights. Built on the Stacks blockchain using Clarity smart contracts, this system ensures that project records cannot be altered or disputed once registered.

## Problem Statement

Students often face challenges in protecting their intellectual property rights for academic projects:
- Difficulty in proving original authorship
- Lack of trusted timestamping mechanisms
- Disputes over project ownership and contributions
- No centralized system for project registration

This system addresses these issues by providing an immutable, blockchain-based registry that creates verifiable proof of ownership at the time of project submission.

## Features

### IP Registry Contract
- **Project Registration**: Store cryptographic hashes of project files with owner identity
- **Timestamp Recording**: Automatic on-chain timestamping of all registrations
- **Immutable Records**: Once registered, project ownership records cannot be altered
- **Ownership Queries**: Public verification of project ownership and registration details

### Ownership Verifier Contract
- **Dispute Resolution**: Verify rightful ownership during claims or disputes
- **Identity Confirmation**: Validate owner identity against registered records
- **Hash Verification**: Confirm project authenticity through hash comparison
- **Historical Tracking**: Access complete ownership history for any registered project

## Architecture

The system consists of two main smart contracts:

1. **ip-registry**: Core contract for storing project hashes, owner identities, and registration metadata on-chain
2. **ownership-verifier**: Secondary contract that confirms rightful ownership during disputes or verification requests

Both contracts operate independently without cross-contract calls, ensuring simplicity and reliability.

## Use Cases

- **Student Project Submission**: Register projects at completion to establish proof of creation
- **Academic Disputes**: Resolve authorship disputes using blockchain evidence
- **Collaboration Tracking**: Document individual and team contributions
- **Research Protection**: Protect novel research ideas and implementations
- **Portfolio Building**: Create verifiable proof of academic work for career purposes

## Technology Stack

- **Blockchain**: Stacks blockchain
- **Smart Contract Language**: Clarity
- **Development Framework**: Clarinet
- **Data Storage**: On-chain permanent storage

## Getting Started

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) installed
- Node.js and npm (for testing)
- Stacks wallet (for deployment)

### Installation

```bash
# Clone the repository
git clone https://github.com/chidimmaajoko/student-project-ip-registry.git

# Navigate to project directory
cd student-project-ip-registry

# Check contracts
clarinet check

# Run tests
npm test
```

### Usage

1. **Register a Project**: Call the registration function with your project hash and identity
2. **Verify Ownership**: Query the contract to verify ownership of any registered project
3. **Resolve Disputes**: Use the ownership verifier to confirm rightful owners during disputes

## Smart Contract Functions

### IP Registry
- `register-project`: Register a new project with hash and owner details
- `get-project-info`: Retrieve registration details for a project
- `verify-owner`: Check if a principal is the registered owner
- `get-registration-timestamp`: Get the block height when project was registered

### Ownership Verifier
- `verify-ownership`: Confirm ownership during dispute resolution
- `check-authenticity`: Verify project hash matches registered data
- `get-ownership-history`: Retrieve complete ownership record
- `validate-claim`: Validate ownership claims with evidence

## Security Considerations

- All data is stored on-chain and publicly verifiable
- Project hashes are cryptographic, ensuring content integrity
- Owner identity is tied to Stacks principal addresses
- No administrative privileges or contract upgrades possible after deployment

## Contributing

Contributions are welcome! Please follow these guidelines:
1. Fork the repository
2. Create a feature branch
3. Make your changes with tests
4. Submit a pull request

## License

MIT License - see LICENSE file for details

## Acknowledgments

Built with Clarity on the Stacks blockchain. Special thanks to the Stacks and Clarinet development communities.

## Contact

For questions, suggestions, or support, please open an issue on GitHub.

---

**Disclaimer**: This system provides technical proof of registration but does not constitute legal protection. Consult with legal professionals for comprehensive intellectual property protection.
