## Overview

The Tokenized Electricity Metering System revolutionizes how prepaid electricity is distributed and tracked. By leveraging blockchain technology, the platform enables:

- **Prepaid Power Credits**: Users purchase electricity credits upfront, tokenized as digital assets
- **Real-time Consumption Tracking**: Automated metering deducts credits per kilowatt-hour consumed
- **Transparent Billing**: All transactions recorded immutably on the blockchain
- **Flexible Tariff Management**: Dynamic pricing based on time-of-day or demand
- **Account Management**: Self-service portal for balance checks and recharge

## Core Features

### User Account Management
- Register new electricity meters with unique identifiers
- Associate wallets with physical meter installations
- Track individual consumption patterns
- Maintain credit balances per account

### Credit Purchase and Distribution
- Buy power credits in bulk or incremental amounts
- Credits tokenized and instantly added to meter balance
- Support for multiple payment channels
- Automatic credit allocation to designated meters

### Consumption Metering
- Per-unit deduction as electricity is consumed
- Real-time balance updates
- Low balance notifications
- Consumption history tracking

### Tariff Structure
- Configurable pricing per kilowatt-hour
- Time-based rate adjustments
- Special pricing for different customer segments
- Emergency credit provisions

### Administrative Controls
- Platform owner manages tariff rates
- Monitor system-wide statistics
- Emergency shutdown capabilities
- Revenue collection and distribution

## Technical Architecture

### Smart Contract Components

**State Management**
- Meter registry with unique identifiers
- User credit balances stored in map structures
- Tariff configuration data
- Consumption logs and timestamps

**Core Functions**
- `register-meter`: Onboard new electricity meters
- `purchase-credits`: Buy prepaid power units
- `consume-power`: Deduct credits based on usage
- `transfer-credits`: Move credits between meters
- `update-tariff`: Administrative price adjustments
- `check-balance`: Query available credits
- `get-consumption-history`: Retrieve usage records

**Security Measures**
- Owner-only administrative functions
- Validation checks on all transactions
- Prevention of negative balances
- Meter ownership verification

## Project Structure

```
power-credit-meter/
├── contracts/
│   └── power-credit-meter.clar    # Main smart contract
├── tests/                          # Contract test suite
├── settings/                       # Network configurations
├── docs/                          # Additional documentation
├── Clarinet.toml                  # Project configuration
├── package.json                   # Dependencies
└── README.md                      # This file
```

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Node.js and npm
- Stacks wallet for deployment

### Installation

```bash
# Clone the project
cd power-credit-meter

# Install dependencies
npm install

# Verify contract syntax
clarinet check

# Run tests
clarinet test
```

### Usage Example

1. **Register a Meter**
   ```clarity
   (contract-call? .power-credit-meter register-meter "METER-001")
   ```

2. **Purchase Credits**
   ```clarity
   (contract-call? .power-credit-meter purchase-credits u1000 "METER-001")
   ```

3. **Consume Power**
   ```clarity
   (contract-call? .power-credit-meter consume-power u50 "METER-001")
   ```

4. **Check Balance**
   ```clarity
   (contract-call? .power-credit-meter check-balance "METER-001")
   ```

## Use Cases

### Residential Applications
- Apartment complexes with individual metering
- Single-family homes on prepaid plans
- Vacation properties with intermittent usage

### Commercial Scenarios
- Small business electricity management
- Co-working spaces with tenant billing
- Pop-up retail locations

### Emerging Markets
- Areas with unreliable payment infrastructure
- Communities transitioning from cash-based systems
- Microgrids and distributed energy networks

## Benefits

**For Consumers**
- No surprise bills or late fees
- Budget control and spending awareness
- Instant recharge capabilities
- Transparent consumption data

**For Utilities**
- Reduced billing and collection costs
- Eliminated bad debt exposure
- Automated payment processing
- Real-time revenue recognition

**For the Platform**
- Immutable audit trail
- Reduced fraud potential
- Scalable infrastructure
- Programmable business logic

## Development Roadmap

- [x] Core metering and credit system
- [ ] Integration with IoT smart meters
- [ ] Mobile application for consumers
- [ ] Multi-currency payment support
- [ ] Advanced analytics dashboard
- [ ] Integration with renewable energy sources
- [ ] Peer-to-peer credit trading

## Security Considerations

- All credit transactions validated before execution
- Ownership verification on sensitive operations
- Protected administrative functions
- Consumption logs for dispute resolution

## License

MIT License - See LICENSE file for details

## Contributing

Contributions welcome. Please submit pull requests with comprehensive test coverage.

## Support

For issues, questions, or contributions, please open an issue in the repository.
