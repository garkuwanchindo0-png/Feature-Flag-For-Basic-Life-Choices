# Feature Flag For Basic Life Choices

A blockchain-based feature flag system that gates everyday decisions behind toggles you'll never flip. Built on the Stacks blockchain using Clarity smart contracts.

## Overview

This project implements a decentralized feature flag management system for life's most trivial decisions. Why make simple choices when you can deploy a smart contract to handle them? The system consists of two innovative smart contracts that bring enterprise-grade A/B testing and canary deployments to your daily routine.

## Contracts

### 1. breakfast-experimentation-platform

A/B tests cereal vs cereal with statistically insignificant outcomes. This contract manages feature flags for breakfast decision-making, allowing you to:

- Create and manage breakfast experiment flags
- Define control and treatment groups for cereal selection
- Track experiment results with questionable statistical rigor
- Roll out breakfast choices gradually to minimize morning regret
- Monitor engagement metrics that don't really matter

**Key Features:**
- Flag creation and ownership management
- Percentage-based rollout controls
- User-specific flag assignments
- Experiment result tracking
- Emergency rollback capabilities for cereal disasters

### 2. laundry-rollout-controller

Canary-deploys one sock at a time to the dryer. This contract provides progressive rollout capabilities for laundry operations, including:

- Incremental sock deployment strategies
- Automated rollback when socks mysteriously disappear
- Load balancing between washing machine and dryer
- Health checks for fabric integrity
- Blue-green deployments for matched pairs

**Key Features:**
- Staged rollout controls
- Sock inventory management
- Deployment health monitoring
- Automatic canary analysis
- Disaster recovery for missing socks

## Architecture

The system uses two independent Clarity smart contracts deployed on the Stacks blockchain. Each contract operates autonomously without cross-contract calls or trait dependencies, ensuring maximum simplicity and reliability.

### Smart Contract Design

- **Language:** Clarity
- **Blockchain:** Stacks
- **Design Pattern:** Standalone contracts with no inter-dependencies
- **Data Storage:** On-chain maps and variables
- **Access Control:** Principal-based ownership and permissions

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Smart contract development tool
- Node.js and npm
- Git

### Installation

```bash
# Clone the repository
git clone <repository-url>
cd Feature-Flag-For-Basic-Life-Choices

# Install dependencies
npm install

# Check contract syntax
clarinet check

# Run tests
npm test
```

### Development Workflow

1. **Write Contracts:** Edit `.clar` files in the `contracts/` directory
2. **Test Locally:** Use `clarinet console` for interactive testing
3. **Run Tests:** Execute automated tests with `npm test`
4. **Deploy:** Use Clarinet deployment plans for testnet/mainnet

## Project Structure

```
Feature-Flag-For-Basic-Life-Choices/
├── contracts/
│   ├── breakfast-experimentation-platform.clar
│   └── laundry-rollout-controller.clar
├── tests/
│   ├── breakfast-experimentation-platform.test.ts
│   └── laundry-rollout-controller.test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml
├── package.json
└── README.md
```

## Usage Examples

### Creating a Breakfast Feature Flag

```clarity
(contract-call? .breakfast-experimentation-platform create-flag
  "lucky-charms-v2"
  u50 ;; 50% rollout
  "Testing new marshmallow shapes"
)
```

### Deploying Socks Progressively

```clarity
(contract-call? .laundry-rollout-controller deploy-sock
  "blue-argyle"
  u10 ;; Start with 10% deployment
)
```

## Testing

Run the test suite to verify contract functionality:

```bash
clarinet test
```

## Deployment

1. Configure network settings in `settings/` directory
2. Update `Clarinet.toml` with deployment parameters
3. Deploy using Clarinet:

```bash
clarinet deploy --testnet
```

## Security Considerations

- All functions include proper authorization checks
- Principal-based access control prevents unauthorized modifications
- Input validation ensures data integrity
- No external dependencies reduce attack surface

## Contributing

Contributions are welcome! Please follow these guidelines:

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass with `clarinet check`
5. Submit a pull request

## License

MIT License - feel free to use this code for your own questionable life decisions.

## Acknowledgments

Built with Clarinet and Clarity for the Stacks blockchain. Because even trivial decisions deserve blockchain immutability.

## Support

For questions, issues, or feature requests, please open an issue on GitHub.

---

*Remember: Life's too short for simple decisions. Always add unnecessary complexity.*
