# MentorChain - Decentralized Skill-Based Mentorship Marketplace

A decentralized platform built on the Stacks blockchain that connects mentors and mentees through structured learning sessions with reputation tracking, session verification, and token-based rewards.

## Overview

MentorChain creates a trustless marketplace where knowledge experts can offer mentorship services and learners can access quality education through blockchain-verified sessions. The platform incentivizes quality teaching through a comprehensive rating system and rewards active participation with MNTR tokens.

## Key Features

### For Mentors
- **Profile Registration**: Create detailed mentor profiles with skill categories and expertise descriptions
- **Flexible Pricing**: Set custom hourly rates for mentorship sessions
- **Reputation System**: Build credibility through verified ratings and session completions
- **Token Rewards**: Earn MNTR tokens for registration, session completion, and high ratings
- **Verification Badge**: Receive platform verification for enhanced credibility

### For Mentees
- **Session Booking**: Book structured learning sessions with verified mentors
- **Skill Tracking**: Maintain a learning portfolio across multiple skill categories
- **Rating System**: Provide feedback on session quality, communication, and knowledge transfer
- **Reputation Building**: Accumulate reputation points through completed sessions
- **Token Incentives**: Earn rewards for active participation

### Platform Features
- **Dual-sided Ratings**: Both mentors and mentees can provide feedback
- **Session Verification**: Blockchain-based proof of completed sessions
- **Anti-fraud Protection**: Prevents self-mentorship and duplicate registrations
- **Transparent Metrics**: Public visibility of mentor ratings and session statistics
- **Token Economics**: Built-in MNTR token with 6 decimal precision

## Token Economics

**Token Name**: MentorChain Token  
**Symbol**: MNTR  
**Decimals**: 6  
**Initial Supply**: Dynamic (minted through platform activity)

### Reward Structure
- **Mentor Registration**: 100 MNTR (100,000,000 base units)
- **Session Completion**: 50 MNTR per participant (mentor + mentee)
- **High Rating Bonus**: 75 MNTR for sessions rated 4+ stars
- **Session Booking Fee**: 10 MNTR (burned to prevent spam)

## Smart Contract Functions

### Public Functions

#### Mentor Functions

**register-mentor**
```clarity
(register-mentor (skill-category (string-ascii 64)) 
                 (expertise-description (string-ascii 256)) 
                 (hourly-rate uint))
```
Registers a new mentor profile with specified skills and pricing.
- Returns: Unique mentor ID
- Rewards: 100 MNTR registration bonus
- Restrictions: One profile per address

**complete-session**
```clarity
(complete-session (session-id uint))
```
Marks a booked session as completed (mentor only).
- Rewards: 50 MNTR to both mentor and mentee
- Updates: Session statistics and reputation scores

#### Mentee Functions

**book-session**
```clarity
(book-session (mentor-id uint) 
              (skill-focus (string-ascii 128)) 
              (duration-hours uint))
```
Books a learning session with a specific mentor.
- Fee: 10 MNTR booking fee (burned)
- Duration: 1-8 hours maximum
- Restrictions: Cannot book with self

#### Universal Functions

**rate-session**
```clarity
(rate-session (session-id uint) 
              (quality-score uint) 
              (communication-score uint) 
              (knowledge-score uint) 
              (feedback (string-ascii 256)))
```
Provides ratings and feedback for completed sessions.
- Scores: 0-5 scale for each category
- Available to: Both mentor and mentee
- Bonus: High ratings (4+) award 75 MNTR to mentor

### Read-Only Functions

**get-mentor**
```clarity
(get-mentor (mentor-id uint))
```
Retrieves complete mentor profile information.

**get-mentor-by-address**
```clarity
(get-mentor-by-address (mentor-address principal))
```
Looks up mentor profile by wallet address.

**get-session**
```clarity
(get-session (session-id uint))
```
Retrieves session details and status.

**get-session-rating**
```clarity
(get-session-rating (session-id uint))
```
Retrieves ratings and feedback for a session.

**get-mentee-profile**
```clarity
(get-mentee-profile (mentee principal))
```
Retrieves mentee learning history and statistics.

**get-balance**
```clarity
(get-balance (account principal))
```
Returns MNTR token balance for an address.

**get-total-sessions**
```clarity
(get-total-sessions)
```
Returns total number of completed sessions on platform.

### Admin Functions

**verify-mentor**
```clarity
(verify-mentor (mentor-id uint))
```
Grants verified status to a mentor (owner only).

**toggle-mentor-status**
```clarity
(toggle-mentor-status (mentor-id uint))
```
Activates or deactivates a mentor profile (owner only).

## Data Structures

### Mentor Profile
```clarity
{
  mentor-address: principal,
  skill-category: (string-ascii 64),
  expertise-description: (string-ascii 256),
  hourly-rate: uint,
  total-sessions: uint,
  average-rating: uint,
  total-ratings: uint,
  verified: bool,
  active: bool,
  joined-at: uint
}
```

### Mentee Profile
```clarity
{
  total-sessions-attended: uint,
  total-spent: uint,
  skills-learning: (list 5 (string-ascii 64)),
  reputation-score: uint,
  join-date: uint,
  last-activity: uint
}
```

### Learning Session
```clarity
{
  mentor-id: uint,
  mentee: principal,
  skill-focus: (string-ascii 128),
  scheduled-at: uint,
  duration-hours: uint,
  session-fee: uint,
  completed: bool,
  mentee-rated: bool,
  mentor-rated: bool,
  created-at: uint
}
```

### Session Rating
```clarity
{
  quality-score: uint,
  communication-score: uint,
  knowledge-score: uint,
  mentee-feedback: (string-ascii 256),
  mentor-feedback: (string-ascii 256)
}
```

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Requested resource does not exist |
| u102 | err-unauthorized | Caller not authorized for this action |
| u103 | err-invalid-input | Invalid parameter provided |
| u104 | err-already-exists | Resource already exists |
| u105 | err-session-not-completed | Session must be completed first |
| u106 | err-already-rated | Session already rated by caller |
| u107 | err-insufficient-balance | Insufficient token balance |
| u108 | err-self-mentorship | Cannot mentor yourself |

## Usage Examples

### Registering as a Mentor
```clarity
(contract-call? .mentorchain register-mentor 
  "Web Development" 
  "Full-stack developer with 10 years experience in React, Node.js, and blockchain" 
  u50000000)
```

### Booking a Session
```clarity
(contract-call? .mentorchain book-session 
  u1 
  "Advanced React Hooks and State Management" 
  u2)
```

### Completing and Rating
```clarity
;; Mentor completes session
(contract-call? .mentorchain complete-session u1)

;; Mentee rates session
(contract-call? .mentorchain rate-session 
  u1 
  u5 
  u5 
  u4 
  "Excellent mentor! Clear explanations and practical examples.")
```

## Security Features

- **Self-mentorship prevention**: Users cannot book sessions with themselves
- **Duplicate prevention**: One mentor profile per wallet address
- **Completion verification**: Only mentors can mark sessions complete
- **Rating restrictions**: Each party can rate only once per session
- **Input validation**: Comprehensive checks on all user inputs
- **Balance verification**: Token operations verify sufficient balance

## Development & Testing

### Prerequisites
- Clarinet CLI
- Stacks blockchain wallet

### Local Testing
```bash
clarinet test
clarinet check
```

### Deployment
```bash
clarinet deploy --testnet
```

## Roadmap

**Phase 1 (Current)**
- Core mentorship marketplace functionality
- Token rewards system
- Reputation tracking

**Phase 2 (Planned)**
- Multi-skill mentor profiles
- Session scheduling with time slots
- Dispute resolution mechanism
- Staking requirements for mentors

**Phase 3 (Future)**
- NFT certificates for completed learning paths
- DAO governance for platform parameters
- Integration with educational institutions
- Video session integration

## Contributing

We welcome contributions to MentorChain! Please submit pull requests with:
- Clear description of changes
- Test coverage for new features
- Documentation updates

## License

MIT License - see LICENSE file for details

## Contact & Support

- **Issues**: GitHub Issues
- **Discussions**: GitHub Discussions
- **Twitter**: @MentorChain
- **Discord**: MentorChain Community

## Acknowledgments

Built with Clarity smart contracts on the Stacks blockchain. Special thanks to the Stacks developer community for their continuous support and feedback.

---

**Disclaimer**: This smart contract is provided as-is. Users should conduct their own security audits before deploying to production. The platform does not guarantee the quality of mentorship services or the credentials of mentors.
