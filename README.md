
## Overview

PeerX is a decentralized peer review platform built on the Stacks blockchain using Clarity smart contracts. It enables transparent, verifiable, and incentivized scholarly evaluations of research papers, addressing issues of bias, lack of transparency, and slow review processes in traditional academic peer review.

## Features

### Core Functionality
- **Research Paper Submission**: Researchers can submit papers with metadata (title, abstract, IPFS hash)
- **Reviewer Registration**: Verified reviewers can register with their credentials and specializations
- **Review Assignment**: Paper authors or administrators can assign qualified reviewers
- **Review Submission**: Reviewers provide ratings, comments, and recommendations
- **Review Verification**: Multi-stage verification process to ensure quality
- **Reputation System**: Track reviewer performance and build trust scores
- **Incentive Mechanism**: Reward reviewers with tokens for quality reviews
- **Dispute Resolution**: Handle disagreements and appeals

### Key Benefits
- **Transparency**: All reviews are recorded on-chain (with optional privacy)
- **Accountability**: Reviewers build reputation over time
- **Speed**: Automated workflows reduce review turnaround time
- **Quality**: Incentives align with thorough, constructive reviews
- **Accessibility**: Open platform for researchers worldwide

## Smart Contract Architecture

### Data Structures
- **Papers**: Stores submission metadata and status
- **Reviewers**: Maintains reviewer profiles and credentials
- **Reviews**: Records review content and ratings
- **Reputation Scores**: Tracks reviewer performance metrics

### Main Functions
1. Paper Management (submit, update status, retrieve)
2. Reviewer Management (register, update profile, verify credentials)
3. Review Workflow (assign, submit, approve, dispute)
4. Reputation System (calculate scores, reward performance)
5. Administrative Controls (emergency pause, parameter updates)

## Project Structure

```
peerx/
├── contracts/
│   └── peerx-core.clar          # Main contract
├── tests/
│   └── peerx-core.test.ts       # Contract tests
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── docs/
│   ├── pr-description.md
│   ├── pr-title.txt
│   └── commit-message.txt
├── Clarinet.toml
├── package.json
└── README.md
```

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd peerx

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
clarinet test
```

### Usage

#### Submit a Research Paper
```clarity
(contract-call? .peerx-core submit-paper 
  "Quantum Computing and Blockchain Security"
  "This paper explores..."
  "QmT5NvUtoM5nWFfrQdVrFtvGfKFmG7AHE8P34isapyhCxX"
  "Computer Science"
)
```

#### Register as a Reviewer
```clarity
(contract-call? .peerx-core register-reviewer
  "Dr. Jane Smith"
  "PhD Computer Science"
  "Blockchain, Cryptography"
)
```

#### Submit a Review
```clarity
(contract-call? .peerx-core submit-review
  u1                          ;; paper-id
  u85                         ;; rating (0-100)
  "Well-structured paper..."  ;; comments
  "accept-with-minor-revisions"
)
```

## Configuration

Edit `Clarinet.toml` to configure:
- Contract deployment settings
- Network parameters
- Initial account balances

## Testing

Run the test suite:
```bash
clarinet test
```

## Development Workflow

1. Write/modify contracts in `contracts/`
2. Run `clarinet check` to validate syntax
3. Write tests in `tests/`
4. Run `clarinet test` to verify functionality
5. Deploy to devnet for integration testing

## Security Considerations

- Only verified reviewers can submit reviews
- Paper authors control reviewer assignments
- Built-in reputation system prevents gaming
- Emergency pause functionality for critical issues
- All state changes are atomic and validated

## Future Enhancements

- Integration with IPFS for decentralized storage
- Privacy-preserving reviews using zero-knowledge proofs
- DAO governance for platform parameters
- Multi-token reward mechanisms
- Cross-chain compatibility

## Contributing

Contributions are welcome! Please follow these steps:
1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

MIT License - see LICENSE file for details

## Contact

For questions or support, please open an issue on GitHub.

## Acknowledgments

Built with Clarity and Clarinet on the Stacks blockchain.
