
MoveDAO is a decentralized autonomous organization (DAO) for shared logistics and transportation services. This smart contract system enables community-driven transport coordination, vehicle sharing, and collective decision-making for transportation infrastructure.

## Features

### Core Functionality
- **Membership Management**: Join the cooperative with STX stake
- **Vehicle Registration**: Register and manage shared vehicles
- **Ride Requests**: Create and manage transportation requests  
- **Proposal System**: Submit and vote on DAO governance proposals
- **Reputation System**: Track member contributions and reliability
- **Revenue Sharing**: Distribute earnings among cooperative members

### Smart Contract Components
- **Member Registration**: Stake-based membership with reputation tracking
- **Vehicle Fleet Management**: Registration, availability, and maintenance tracking
- **Request Coordination**: Ride matching and scheduling system
- **Governance**: Proposal creation, voting, and execution
- **Economics**: Fee collection, revenue distribution, and incentives

## Technical Details

### Data Structures
- **Members**: STX stake, reputation score, join date, active status
- **Vehicles**: Owner, capacity, location, availability, maintenance status
- **Requests**: Origin/destination, passenger count, fare, status
- **Proposals**: Title, description, votes, execution status

### Key Functions
- `join-cooperative`: Become a DAO member with STX stake
- `register-vehicle`: Add vehicle to shared fleet
- `create-request`: Submit transportation request
- `fulfill-request`: Accept and complete ride request
- `submit-proposal`: Create governance proposal
- `vote-on-proposal`: Participate in DAO governance
- `distribute-revenue`: Share earnings among members

## Usage

### For Riders
1. Join the cooperative by staking STX
2. Create ride requests with origin/destination
3. Pay fares through the smart contract
4. Rate drivers and build reputation

### For Drivers
1. Join the cooperative and register vehicles
2. Accept ride requests from the queue
3. Complete rides and receive payment
4. Participate in governance decisions

### For the Community
1. Propose improvements and new routes
2. Vote on resource allocation
3. Share in collective revenue
4. Build sustainable transport networks

## Getting Started

### Prerequisites
- Clarinet CLI installed
- Stacks wallet with STX for staking

### Installation
```bash
git clone <repository>
cd move-dao
clarinet check
```

### Testing
```bash
clarinet test
```

## Contract Architecture

The MoveDAO contract implements a complete transport cooperative system with:
- Decentralized membership and governance
- Shared vehicle fleet management  
- Automated fare collection and distribution
- Reputation-based matching system
- Community-driven decision making

## Contributing

1. Join the DAO as a member
2. Submit proposals for improvements
3. Participate in governance votes
4. Contribute code via standard Git workflow

## License

MIT License - See LICENSE file for details