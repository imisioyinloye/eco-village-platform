;; Community Governance Contract
;; Manages eco-village governance through consensus decision-making,
;; resource allocation, meeting coordination, and conflict resolution.

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u200))
(define-constant err-not-member (err u201))
(define-constant err-proposal-not-found (err u202))
(define-constant err-invalid-proposal (err u203))
(define-constant err-already-voted (err u204))
(define-constant err-voting-closed (err u205))
(define-constant err-meeting-not-found (err u206))
(define-constant err-resource-not-found (err u207))
(define-constant err-insufficient-balance (err u208))
(define-constant err-unauthorized (err u209))

;; Proposal status codes
(define-constant status-active u1)
(define-constant status-passed u2)
(define-constant status-rejected u3)
(define-constant status-executed u4)

;; Data Variables
(define-data-var proposal-counter uint u0)
(define-data-var meeting-counter uint u0)
(define-data-var resource-counter uint u0)
(define-data-var member-count uint u0)
(define-data-var quorum-percentage uint u51)

;; Data Maps
(define-map proposals
  { proposal-id: uint }
  {
    proposer: principal,
    title: (string-utf8 256),
    description: (string-utf8 1024),
    votes-for: uint,
    votes-against: uint,
    votes-abstain: uint,
    status: uint,
    created-at: uint,
    voting-deadline: uint,
    execution-timestamp: uint,
    category: (string-ascii 50)
  }
)

(define-map votes
  { proposal-id: uint, voter: principal }
  { vote-type: uint, voted-at: uint }
)

(define-map members
  { member: principal }
  {
    joined-at: uint,
    active: bool,
    proposals-created: uint,
    votes-cast: uint,
    reputation-score: uint
  }
)

(define-map community-resources
  { resource-id: uint }
  {
    name: (string-utf8 128),
    total-amount: uint,
    allocated-amount: uint,
    manager: principal,
    created-at: uint,
    resource-type: (string-ascii 50)
  }
)

(define-map resource-allocations
  { resource-id: uint, recipient: principal }
  { amount: uint, allocated-at: uint, purpose: (string-utf8 256) }
)

(define-map meetings
  { meeting-id: uint }
  {
    organizer: principal,
    title: (string-utf8 256),
    description: (string-utf8 512),
    scheduled-time: uint,
    duration: uint,
    location: (string-utf8 128),
    attendee-count: uint,
    status: (string-ascii 20)
  }
)

(define-map meeting-attendees
  { meeting-id: uint, attendee: principal }
  { confirmed: bool, attended: bool }
)

;; Read-only functions

(define-read-only (get-proposal (proposal-id uint))
  (ok (map-get? proposals { proposal-id: proposal-id }))
)

(define-read-only (get-member-info (member principal))
  (ok (map-get? members { member: member }))
)

(define-read-only (get-vote (proposal-id uint) (voter principal))
  (ok (map-get? votes { proposal-id: proposal-id, voter: voter }))
)

(define-read-only (get-resource (resource-id uint))
  (ok (map-get? community-resources { resource-id: resource-id }))
)

(define-read-only (get-allocation (resource-id uint) (recipient principal))
  (ok (map-get? resource-allocations { resource-id: resource-id, recipient: recipient }))
)

(define-read-only (get-meeting (meeting-id uint))
  (ok (map-get? meetings { meeting-id: meeting-id }))
)

(define-read-only (get-meeting-attendance (meeting-id uint) (attendee principal))
  (ok (map-get? meeting-attendees { meeting-id: meeting-id, attendee: attendee }))
)

(define-read-only (get-proposal-counter)
  (ok (var-get proposal-counter))
)

(define-read-only (get-member-count)
  (ok (var-get member-count))
)

(define-read-only (get-quorum-percentage)
  (ok (var-get quorum-percentage))
)

(define-read-only (calculate-quorum-required)
  (ok (/ (* (var-get member-count) (var-get quorum-percentage)) u100))
)

(define-read-only (has-quorum (proposal-id uint))
  (match (map-get? proposals { proposal-id: proposal-id })
    proposal
      (let
        (
          (total-votes (+ (+ (get votes-for proposal) (get votes-against proposal)) (get votes-abstain proposal)))
          (required-votes (/ (* (var-get member-count) (var-get quorum-percentage)) u100))
        )
        (ok (>= total-votes required-votes))
      )
    err-proposal-not-found
  )
)

;; Public functions

(define-public (register-member)
  (let
    (
      (existing-member (map-get? members { member: tx-sender }))
    )
    (asserts! (is-none existing-member) err-not-member)
    
    (map-set members
      { member: tx-sender }
      {
        joined-at: stacks-block-height,
        active: true,
        proposals-created: u0,
        votes-cast: u0,
        reputation-score: u100
      }
    )
    
    (var-set member-count (+ (var-get member-count) u1))
    (ok true)
  )
)

(define-public (create-proposal
  (title (string-utf8 256))
  (description (string-utf8 1024))
  (voting-duration uint)
  (category (string-ascii 50))
)
  (let
    (
      (new-proposal-id (+ (var-get proposal-counter) u1))
      (member-info (unwrap! (map-get? members { member: tx-sender }) err-not-member))
    )
    (asserts! (get active member-info) err-not-member)
    (asserts! (> voting-duration u0) err-invalid-proposal)
    
    (map-set proposals
      { proposal-id: new-proposal-id }
      {
        proposer: tx-sender,
        title: title,
        description: description,
        votes-for: u0,
        votes-against: u0,
        votes-abstain: u0,
        status: status-active,
        created-at: stacks-block-height,
        voting-deadline: (+ stacks-block-height voting-duration),
        execution-timestamp: u0,
        category: category
      }
    )
    
    (map-set members
      { member: tx-sender }
      (merge member-info { proposals-created: (+ (get proposals-created member-info) u1) })
    )
    
    (var-set proposal-counter new-proposal-id)
    (ok new-proposal-id)
  )
)

(define-public (cast-vote (proposal-id uint) (vote-type uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-proposal-not-found))
      (member-info (unwrap! (map-get? members { member: tx-sender }) err-not-member))
      (existing-vote (map-get? votes { proposal-id: proposal-id, voter: tx-sender }))
    )
    (asserts! (get active member-info) err-not-member)
    (asserts! (is-none existing-vote) err-already-voted)
    (asserts! (< stacks-block-height (get voting-deadline proposal)) err-voting-closed)
    (asserts! (is-eq (get status proposal) status-active) err-voting-closed)
    (asserts! (<= vote-type u2) err-invalid-proposal)
    
    (map-set votes
      { proposal-id: proposal-id, voter: tx-sender }
      { vote-type: vote-type, voted-at: stacks-block-height }
    )
    
    (let
      (
        (updated-proposal
          (if (is-eq vote-type u0)
            (merge proposal { votes-for: (+ (get votes-for proposal) u1) })
            (if (is-eq vote-type u1)
              (merge proposal { votes-against: (+ (get votes-against proposal) u1) })
              (merge proposal { votes-abstain: (+ (get votes-abstain proposal) u1) })
            )
          )
        )
      )
      (map-set proposals
        { proposal-id: proposal-id }
        updated-proposal
      )
    )
    
    (map-set members
      { member: tx-sender }
      (merge member-info { votes-cast: (+ (get votes-cast member-info) u1) })
    )
    
    (ok true)
  )
)

(define-public (finalize-proposal (proposal-id uint))
  (let
    (
      (proposal (unwrap! (map-get? proposals { proposal-id: proposal-id }) err-proposal-not-found))
    )
    (asserts! (>= stacks-block-height (get voting-deadline proposal)) err-voting-closed)
    (asserts! (is-eq (get status proposal) status-active) err-invalid-proposal)
    
    (let
      (
        (votes-for (get votes-for proposal))
        (votes-against (get votes-against proposal))
        (total-votes (+ (+ votes-for votes-against) (get votes-abstain proposal)))
        (quorum-met (>= total-votes (/ (* (var-get member-count) (var-get quorum-percentage)) u100)))
        (new-status (if (and quorum-met (> votes-for votes-against)) status-passed status-rejected))
      )
      (map-set proposals
        { proposal-id: proposal-id }
        (merge proposal { status: new-status })
      )
      (ok new-status)
    )
  )
)

(define-public (create-resource
  (name (string-utf8 128))
  (total-amount uint)
  (resource-type (string-ascii 50))
)
  (let
    (
      (new-resource-id (+ (var-get resource-counter) u1))
      (member-info (unwrap! (map-get? members { member: tx-sender }) err-not-member))
    )
    (asserts! (get active member-info) err-not-member)
    (asserts! (> total-amount u0) err-invalid-proposal)
    
    (map-set community-resources
      { resource-id: new-resource-id }
      {
        name: name,
        total-amount: total-amount,
        allocated-amount: u0,
        manager: tx-sender,
        created-at: stacks-block-height,
        resource-type: resource-type
      }
    )
    
    (var-set resource-counter new-resource-id)
    (ok new-resource-id)
  )
)

(define-public (allocate-resource
  (resource-id uint)
  (recipient principal)
  (amount uint)
  (purpose (string-utf8 256))
)
  (let
    (
      (resource (unwrap! (map-get? community-resources { resource-id: resource-id }) err-resource-not-found))
      (available (- (get total-amount resource) (get allocated-amount resource)))
    )
    (asserts! (is-eq tx-sender (get manager resource)) err-unauthorized)
    (asserts! (>= available amount) err-insufficient-balance)
    
    (map-set resource-allocations
      { resource-id: resource-id, recipient: recipient }
      { amount: amount, allocated-at: stacks-block-height, purpose: purpose }
    )
    
    (map-set community-resources
      { resource-id: resource-id }
      (merge resource { allocated-amount: (+ (get allocated-amount resource) amount) })
    )
    
    (ok true)
  )
)

(define-public (schedule-meeting
  (title (string-utf8 256))
  (description (string-utf8 512))
  (scheduled-time uint)
  (duration uint)
  (location (string-utf8 128))
)
  (let
    (
      (new-meeting-id (+ (var-get meeting-counter) u1))
      (member-info (unwrap! (map-get? members { member: tx-sender }) err-not-member))
    )
    (asserts! (get active member-info) err-not-member)
    (asserts! (> scheduled-time stacks-block-height) err-invalid-proposal)
    
    (map-set meetings
      { meeting-id: new-meeting-id }
      {
        organizer: tx-sender,
        title: title,
        description: description,
        scheduled-time: scheduled-time,
        duration: duration,
        location: location,
        attendee-count: u0,
        status: "scheduled"
      }
    )
    
    (var-set meeting-counter new-meeting-id)
    (ok new-meeting-id)
  )
)

(define-public (confirm-attendance (meeting-id uint))
  (let
    (
      (meeting (unwrap! (map-get? meetings { meeting-id: meeting-id }) err-meeting-not-found))
      (member-info (unwrap! (map-get? members { member: tx-sender }) err-not-member))
    )
    (asserts! (get active member-info) err-not-member)
    
    (map-set meeting-attendees
      { meeting-id: meeting-id, attendee: tx-sender }
      { confirmed: true, attended: false }
    )
    
    (map-set meetings
      { meeting-id: meeting-id }
      (merge meeting { attendee-count: (+ (get attendee-count meeting) u1) })
    )
    
    (ok true)
  )
)

