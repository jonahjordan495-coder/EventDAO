EventDAO is a decentralized autonomous organization (DAO) for community-run event management on the Stacks blockchain. This smart contract enables community members to propose, vote on, and manage events in a transparent and democratic way.

## Features

### Core Functionality
- **Event Proposals**: Community members can propose new events with details like name, description, location, date, and required funding
- **Voting System**: DAO members can vote on proposed events (approve/reject)
- **Event Management**: Track event status through different stages (proposed, approved, active, completed, cancelled)
- **Member Management**: Add/remove DAO members with voting rights
- **Funding Tracking**: Track funding requirements and allocations for events
- **Quorum Requirements**: Configurable voting thresholds for decision making

### Event Lifecycle
1. **Proposal**: Members propose events with details and funding requirements
2. **Voting**: Members vote to approve or reject proposed events
3. **Approval**: Events that meet quorum and approval thresholds are approved
4. **Execution**: Approved events become active and can be managed
5. **Completion**: Events can be marked as completed or cancelled

## Contract Architecture

### Data Structures
- **Events**: Store event details, status, voting results, and metadata
- **Members**: Track DAO membership and voting power
- **Votes**: Record individual member votes on proposals
- **DAO Configuration**: Manage voting thresholds and parameters

### Key Functions
- `propose-event`: Submit new event proposals
- `vote-on-event`: Cast votes on proposed events
- `execute-event`: Activate approved events
- `complete-event`: Mark events as finished
- `add-member`: Add new DAO members
- `remove-member`: Remove DAO members
- `get-event-details`: Query event information
- `get-voting-results`: Check voting status

## Usage

### For DAO Members
1. Join the DAO by being added as a member
2. Propose events by calling `propose-event` with event details
3. Vote on proposed events using `vote-on-event`
4. Participate in event management and execution

### For Event Organizers
1. Submit detailed event proposals including funding requirements
2. Campaign for community support and votes
3. Execute approved events and manage their lifecycle
4. Report completion and outcomes

## Configuration

The DAO operates with configurable parameters:
- **Voting Period**: Time allowed for voting on proposals
- **Quorum Threshold**: Minimum participation required for valid votes
- **Approval Threshold**: Percentage of votes needed for approval
- **Member Limits**: Maximum number of DAO members

## Development

### Setup
```bash
# Clone and setup
cd EventDAO
clarinet check

# Run tests
npm test
```

### Contract Structure
- `contracts/event-dao.clar` - Main DAO contract
- `tests/` - Test files for contract functionality
- `settings/` - Network configuration files

## Security Considerations

- Only approved DAO members can vote
- Events cannot be modified after voting begins
- Voting results are immutable once finalized
- Member management requires existing member approval

## Future Enhancements

- Multi-signature event execution
- Reputation-based voting weights
- Event feedback and rating systems
- Integration with external funding mechanisms
- Automated event reminders and notifications

## License

This project is open source and available under the MIT License.