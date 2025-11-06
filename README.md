# Airport Baggage Tracking System

A blockchain-based airline baggage management system that tracks luggage movement throughout the travel journey, reduces lost bags, and coordinates efficient reunification when misrouting occurs.

## Overview

The Airport Baggage Tracking System is a decentralized smart contract solution built on the Stacks blockchain using Clarity. This platform provides real-time baggage tracking and management capabilities to:

- Track baggage location at every checkpoint in the journey
- Detect and flag misrouted or delayed baggage
- Coordinate reunification efforts for separated bags
- Process and manage lost baggage claims
- Optimize handling efficiency through data analytics
- Provide transparent accountability for all stakeholders

## Features

### Core Functionality

- **Real-Time Tracking**: Monitor baggage location from check-in through arrival at every scan point
- **Misrouting Detection**: Automatically identify bags that deviate from expected routing
- **Reunification Coordination**: Manage logistics of returning misrouted bags to owners
- **Claims Processing**: Handle lost baggage claims with transparent status tracking
- **Handling Optimization**: Collect data to improve baggage handling efficiency
- **Multi-Airline Support**: Track bags across airline partnerships and connections

## Smart Contracts

### baggage-tracker

The main contract that manages all baggage tracking operations, including:

- Baggage registration and tracking
- Location updates at scan points
- Misrouting detection and alerts
- Reunification coordination
- Claims management
- Performance metrics and analytics

## Technical Architecture

### Data Structures

- **Baggage Records**: Store bag details, owner, flight info, and current status
- **Location History**: Track complete journey with timestamps at each checkpoint
- **Claims**: Manage lost baggage claims with resolution tracking
- **Reunification Logs**: Coordinate delivery of misrouted bags
- **Performance Metrics**: Aggregate data for efficiency analysis

### Security Features

- Airline-authorized updates only
- Immutable tracking history
- Passenger privacy protection
- Claim verification requirements
- Audit trail for accountability

## Getting Started

### Prerequisites

- [Clarinet](https://github.com/hirosystems/clarinet) - Clarity smart contract development tool
- [Stacks Wallet](https://www.hiro.so/wallet) - For interacting with deployed contracts

### Installation

```bash
# Clone the repository
git clone https://github.com/vaporizerall/Airport-baggage-tracking.git
cd Airport-baggage-tracking

# Install dependencies
npm install

# Run tests
clarinet test

# Check contract syntax
clarinet check
```

### Development

```bash
# Start Clarinet console
clarinet console

# Deploy to devnet
clarinet integrate
```

## Usage Examples

### Register Baggage

```clarity
(contract-call? .baggage-tracker register-baggage
  "BA123456"  ;; Bag tag ID
  'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM  ;; Passenger
  "AA1234"  ;; Flight number
  "JFK-LAX")  ;; Route
```

### Update Location

```clarity
(contract-call? .baggage-tracker update-location
  "BA123456"
  "JFK-CHECKIN"
  u1730000000)  ;; Timestamp
```

### Report Misrouting

```clarity
(contract-call? .baggage-tracker flag-misrouting
  "BA123456"
  "Bag scanned at wrong airport")
```

### File Claim

```clarity
(contract-call? .baggage-tracker file-claim
  "BA123456"
  "Bag not received at destination"
  u500)  ;; Compensation requested
```

## Benefits

### For Passengers

- **Real-Time Visibility**: Track bag location throughout journey
- **Reduced Anxiety**: Know exactly where luggage is at all times
- **Faster Reunification**: Efficient coordination when bags are misrouted
- **Transparent Claims**: Clear status updates on lost baggage claims
- **Better Service**: Improved accountability leads to better handling

### For Airlines

- **Reduced Lost Baggage**: Early detection prevents complete loss
- **Lower Costs**: Fewer compensation payouts and expedited shipping costs
- **Improved Efficiency**: Data-driven insights optimize handling operations
- **Enhanced Reputation**: Better baggage handling improves customer satisfaction
- **Regulatory Compliance**: Complete audit trails for reporting requirements

### For Airports

- **Streamlined Operations**: Coordinated tracking across all airlines
- **Resource Optimization**: Better allocation of baggage handling resources
- **Problem Detection**: Early identification of system bottlenecks
- **Performance Metrics**: Data to measure and improve operations
- **Reduced Congestion**: Faster bag processing reduces terminal congestion

## Contract Functions

### Baggage Management

- `register-baggage`: Register new baggage with passenger and flight details
- `update-location`: Record bag scan at checkpoint
- `update-status`: Change baggage status (in-transit, delivered, lost, etc.)
- `flag-misrouting`: Mark bag as misrouted and initiate recovery

### Reunification

- `initiate-reunification`: Start process to return misrouted bag
- `update-reunification-status`: Track delivery progress
- `confirm-delivery`: Confirm bag returned to passenger

### Claims Processing

- `file-claim`: Submit lost baggage claim
- `update-claim-status`: Process claim through resolution stages
- `approve-claim`: Approve compensation
- `deny-claim`: Reject claim with reason

### Query Functions

- `get-baggage-info`: Retrieve complete bag information
- `get-location-history`: View full journey tracking
- `get-claim-status`: Check claim processing status
- `get-misrouted-count`: Statistics on misrouting incidents
- `get-handling-metrics`: Performance data for analysis

## Performance Metrics

The system tracks key performance indicators:

- **On-time Delivery Rate**: Percentage of bags arriving with passengers
- **Misrouting Rate**: Frequency of routing errors
- **Reunification Time**: Average time to return misrouted bags
- **Claim Resolution Time**: Average time to process claims
- **Handling Efficiency**: Scan-to-scan time at checkpoints

## Roadmap

- [ ] IoT integration with RFID/BLE bag tags
- [ ] Mobile app for passenger tracking
- [ ] Integration with airline reservation systems
- [ ] Predictive analytics for misrouting prevention
- [ ] Automated compensation processing
- [ ] Cross-airline baggage transfer protocols
- [ ] AI-powered routing optimization
- [ ] Real-time notification system

## Contributing

Contributions are welcome! Please feel free to submit pull requests or open issues for bugs, feature requests, or documentation improvements.

## License

MIT License - see LICENSE file for details

## Support

For questions, issues, or support, please open an issue on GitHub or contact the development team.

## Acknowledgments

Built with Clarity for the Stacks blockchain, leveraging Bitcoin's security for transparent and immutable baggage tracking that protects passengers and improves airline operations.
