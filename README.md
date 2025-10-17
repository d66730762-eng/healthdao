
## Overview

HealthDAO is a decentralized community health fund built on the Stacks blockchain using Clarity smart contracts. The system enables communities to pool resources for supporting local clinics, with transparent fund allocation, clinic registration, and democratic governance for healthcare funding decisions.

## System Architecture

The HealthDAO system consists of two main smart contracts:

1. **Health Fund Contract (`health-fund.clar`)** - Core funding and distribution logic
2. **Clinic Registry Contract (`clinic-registry.clar`)** - Clinic registration and verification management

## How It Works

### Community Health Fund Process

1. **Contribute to Fund**: Community members contribute STX to the health fund pool
2. **Clinic Registration**: Local clinics register and get verified in the system
3. **Fund Allocation**: Verified clinics can request funding for specific health programs
4. **Community Voting**: Contributors vote on funding proposals from clinics
5. **Fund Distribution**: Approved funding is automatically distributed to clinics
6. **Impact Tracking**: All funding and outcomes are tracked transparently

### Key Features

- **Decentralized Funding**: Community-driven healthcare financing
- **Transparent Allocation**: All fund movements tracked on-chain
- **Democratic Governance**: Voting system for funding decisions
- **Clinic Verification**: Registry system for legitimate healthcare providers
- **Impact Reporting**: Clinics report outcomes and fund usage
- **Emergency Fund**: Reserve pool for urgent health emergencies

## Contract Functions

### Health Fund Contract

#### Public Functions
- `contribute-to-fund` - Add STX to the community health fund
- `request-funding` - Clinics request funding for health programs
- `vote-on-proposal` - Contributors vote on funding proposals
- `execute-proposal` - Execute approved funding proposals
- `report-outcome` - Clinics report program outcomes
- `emergency-withdraw` - Emergency fund access (admin only)

#### Read-Only Functions
- `get-fund-balance` - View total fund balance
- `get-proposal` - View proposal details
- `get-contributor` - View contributor information
- `get-voting-results` - Check proposal voting status
- `get-total-contributors` - View contributor count

### Clinic Registry Contract

#### Public Functions
- `register-clinic` - Register a new healthcare clinic
- `verify-clinic` - Verify clinic credentials (admin only)
- `update-clinic-info` - Update clinic information
- `deactivate-clinic` - Deactivate clinic registration

#### Read-Only Functions
- `get-clinic` - View clinic details
- `get-clinic-status` - Check clinic verification status
- `get-total-clinics` - View total registered clinics
- `is-clinic-verified` - Check if clinic is verified

## Fund Parameters

- **Minimum Contribution**: 1 STX
- **Voting Period**: 7 days (100,800 blocks)
- **Approval Threshold**: 51% of contributor votes
- **Emergency Reserve**: 10% of total fund
- **Maximum Single Request**: 10% of fund balance

## Governance Features

- **Contributor Voting Power**: Proportional to contribution amount
- **Proposal Requirements**: Must be from verified clinic
- **Voting Period**: Fixed duration for proposal voting
- **Automatic Execution**: Approved proposals execute automatically
- **Transparency**: All votes and decisions recorded on-chain

## Security Features

- **Admin Controls**: Critical functions restricted to contract administrators
- **Verification System**: Only verified clinics can request funding
- **Time-locked Voting**: Proposals have mandatory voting periods
- **Emergency Mechanisms**: Reserved funds for urgent healthcare needs
- **Audit Trail**: Complete transaction history maintained

## Usage Examples

### Contributing to the Fund
```clarity
;; Community member contributes 10 STX to health fund
(contract-call? .health-fund contribute-to-fund u10000000)
```

### Clinic Requesting Funding
```clarity
;; Clinic requests 50 STX for vaccination program
(contract-call? .health-fund request-funding u50000000 "Vaccination Program" "Community immunization initiative")
```

### Voting on Proposals
```clarity
;; Contributor votes YES on proposal ID 1
(contract-call? .health-fund vote-on-proposal u1 true)
```

## Development Setup

### Prerequisites
- Clarinet CLI installed
- Stacks wallet for testing

### Installation
```bash
# Clone and setup
cd healthdao
clarinet check
clarinet test
```

### Testing
```bash
# Run all tests
clarinet test

# Check contract syntax
clarinet check
```

## Project Structure

```
healthdao/
├── contracts/
│   ├── health-fund.clar       # Main health fund contract
│   └── clinic-registry.clar   # Clinic registration contract
├── tests/
│   ├── health-fund_test.ts    # Health fund contract tests
│   └── clinic-registry_test.ts
├── settings/
│   ├── Devnet.toml
│   ├── Testnet.toml
│   └── Mainnet.toml
├── Clarinet.toml              # Project configuration
├── package.json               # Node.js dependencies
└── README.md                  # This file
```

## Smart Contract Addresses

### Development (Devnet)
- Health Fund: `ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.health-fund`
- Clinic Registry: `ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM.clinic-registry`

## Governance Process

### Proposal Lifecycle
1. **Submission**: Verified clinic submits funding proposal
2. **Review Period**: 24-hour review period for proposal validation
3. **Voting Period**: 7-day voting period for community decision
4. **Execution**: Automatic execution if proposal passes threshold
5. **Reporting**: Clinic reports outcomes and fund usage

### Voting Mechanics
- **Voting Power**: Proportional to STX contribution amount
- **Quorum**: Minimum 30% of contributors must participate
- **Threshold**: 51% approval required for proposal passage
- **Delegation**: Contributors can delegate voting power

## Use Cases

### Community Health Initiatives
- **Vaccination Programs**: Community-wide immunization campaigns
- **Health Screenings**: Preventive health checkups for residents
- **Emergency Medical**: Urgent healthcare funding for disasters
- **Equipment Purchase**: Medical equipment for local clinics
- **Health Education**: Community health awareness programs

### Clinic Support
- **Operational Funding**: Support for daily clinic operations
- **Staff Training**: Healthcare worker skill development
- **Infrastructure**: Clinic facility improvements
- **Supplies**: Medical supplies and medications
- **Technology**: Health information systems

## Impact Measurement

- **Health Outcomes**: Track improvements in community health metrics
- **Fund Utilization**: Monitor how efficiently funds are used
- **Clinic Performance**: Measure clinic service delivery metrics
- **Community Engagement**: Track contributor participation levels
- **Transparency Reports**: Regular public reporting on fund activities

## Risk Considerations

- **Smart Contract Risk**: Code bugs could affect fund security
- **Governance Risk**: Potential for voting manipulation or collusion
- **Regulatory Risk**: Healthcare regulations may affect operations
- **Clinic Risk**: Possibility of fraudulent or ineffective clinics
- **Market Risk**: STX value fluctuations affect fund purchasing power

## Future Enhancements

- **Multi-token Support**: Accept various cryptocurrencies
- **Oracle Integration**: Real-world health data verification
- **Insurance Integration**: Connect with health insurance systems
- **Mobile Interface**: Community mobile app for fund interaction
- **Impact Tokens**: Reward tokens for positive health outcomes
- **Cross-chain Support**: Expand to other blockchain networks

## Regulatory Compliance

- **Healthcare Regulations**: Designed to comply with healthcare funding laws
- **Financial Compliance**: Meets requirements for community fund management
- **Privacy Protection**: Protects sensitive health information
- **Audit Requirements**: Built-in audit trails for regulatory reporting
- **KYC/AML**: Know Your Customer and Anti-Money Laundering considerations

## Community Benefits

### For Contributors
- **Transparent Impact**: See exactly how contributions help the community
- **Democratic Control**: Vote on how healthcare funds are allocated
- **Tax Benefits**: Potential tax advantages for charitable contributions
- **Community Health**: Benefit from improved local healthcare services

### For Clinics
- **Sustainable Funding**: Access to community-supported healthcare funding
- **Reduced Bureaucracy**: Direct funding without complex grant processes
- **Community Connection**: Stronger ties with local community
- **Outcome Focus**: Incentives for positive health outcomes

### For Communities
- **Better Healthcare**: Improved access to quality healthcare services
- **Local Control**: Community decides healthcare funding priorities
- **Transparency**: Open visibility into healthcare fund usage
- **Collective Action**: Coordinate community healthcare initiatives

## License

MIT License - see LICENSE file for details

## Contributing

Contributions welcome! Please read CONTRIBUTING.md for guidelines.

## Support

For questions or issues, please open a GitHub issue or contact the development team.

## Disclaimer

This system is for community health funding coordination. Always consult with healthcare professionals and legal advisors for medical and regulatory guidance.