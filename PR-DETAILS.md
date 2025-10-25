## Overview

This PR introduces two comprehensive smart contracts to the eco-village platform, enabling sustainable community management through blockchain technology.

## Changes

### 1. Sustainability Metrics Contract (`sustainability-metrics.clar`)

A complete ecological tracking system featuring:

- **Metrics Submission**: Record carbon footprint, water usage, energy consumption, waste generation, recycling rates, and biodiversity scores
- **Goal Management**: Create sustainability targets with deadlines and track achievement progress  
- **Historical Tracking**: Maintain monthly aggregates for trend analysis and continuous improvement
- **Reporter Statistics**: Track individual contribution counts and submission history
- **Calculated Metrics**: Derive recycling rates and carbon efficiency from raw data

**Key Functions**:
- `submit-metric`: Log ecological indicators with automatic aggregation
- `create-goal`: Define sustainability targets with validation
- `mark-goal-achieved`: Update goal completion status
- `get-monthly-aggregate`: Access historical data by year/month
- `calculate-recycling-rate`: Compute waste diversion percentages

### 2. Community Governance Contract (`community-governance.clar`)

A democratic decision-making framework including:

- **Membership System**: Register community members with reputation tracking
- **Proposal Mechanism**: Create, vote on, and finalize community decisions with configurable quorum
- **Resource Management**: Allocate community resources transparently with manager permissions
- **Meeting Coordination**: Schedule gatherings, track attendance confirmations
- **Voting System**: Support for/against/abstain votes with deadline enforcement

**Key Functions**:
- `register-member`: Join the community with initial reputation
- `create-proposal`: Submit ideas for community consideration  
- `cast-vote`: Participate in decision-making (one vote per member)
- `finalize-proposal`: Close voting and determine outcomes
- `create-resource`: Register community assets for allocation
- `allocate-resource`: Distribute resources with purpose documentation
- `schedule-meeting`: Organize community gatherings
- `confirm-attendance`: RSVP for scheduled meetings

## Technical Details

**Contract Statistics**:
- `sustainability-metrics.clar`: 284 lines
- `community-governance.clar`: 407 lines

**Validation Status**: ✅ All contracts pass `clarinet check` with 0 errors (31 warnings for unchecked data inputs)

**Features Implemented**:
- Full Clarity syntax compliance
- No cross-contract dependencies or trait usage
- Read-only functions for data queries
- Public functions with comprehensive validation
- Private helper functions for internal logic
- Constants for error codes and status values
- Multiple data maps for relational storage

## Testing

TypeScript test scaffolds generated for both contracts:
- `tests/sustainability-metrics.test.ts`
- `tests/community-governance.test.ts`

## Benefits

### For Eco-Villages
- **Transparency**: All metrics and decisions recorded immutably on-chain
- **Accountability**: Clear tracking of resource allocation and member participation
- **Data-Driven**: Historical data enables informed sustainability decisions
- **Democratic**: Every member has equal voice in community governance

### Technical
- **Scalable**: Efficient data structures supporting growing communities
- **Composable**: Clean interfaces ready for future integration
- **Maintainable**: Well-structured code with comprehensive inline documentation

## Next Steps

Recommended follow-up work:
1. Implement comprehensive unit tests for all public functions
2. Add integration tests for cross-function workflows
3. Deploy to testnet for community testing
4. Create frontend interfaces for contract interaction
5. Document API specifications for third-party integrations

## Code Quality

- ✅ Syntactically valid Clarity code
- ✅ Logical validation and error handling
- ✅ Descriptive function and variable names
- ✅ Inline comments explaining complex logic
- ✅ Consistent formatting and structure
