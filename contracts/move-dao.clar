;; title: MoveDAO - Decentralized Transport Cooperative
;; version: 1.0.0
;; summary: A DAO for shared logistics and transportation services
;; description: Smart contract enabling community-driven transport coordination,
;;              vehicle sharing, and collective decision-making for transportation

;; constants
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-ALREADY-MEMBER (err u101))
(define-constant ERR-NOT-MEMBER (err u102))
(define-constant ERR-INSUFFICIENT-STAKE (err u103))
(define-constant ERR-VEHICLE-EXISTS (err u104))
(define-constant ERR-VEHICLE-NOT-FOUND (err u105))
(define-constant ERR-REQUEST-NOT-FOUND (err u106))
(define-constant ERR-INVALID-STATUS (err u107))
(define-constant ERR-PROPOSAL-NOT-FOUND (err u108))
(define-constant ERR-ALREADY-VOTED (err u109))
(define-constant ERR-VOTING-ENDED (err u110))
(define-constant ERR-INSUFFICIENT-FUNDS (err u111))

(define-constant MIN-STAKE u1000000) ;; 1 STX minimum stake
(define-constant PROPOSAL-DURATION u144) ;; ~24 hours in blocks
(define-constant QUORUM-THRESHOLD u51) ;; 51% quorum required

;; data vars
(define-data-var contract-owner principal tx-sender)
(define-data-var total-members uint u0)
(define-data-var total-vehicles uint u0)
(define-data-var total-requests uint u0)
(define-data-var total-proposals uint u0)
(define-data-var total-revenue uint u0)

;; data maps
;; Member data: stake, reputation, join-block, active status
(define-map members principal
  {
    stake: uint,
    reputation: uint,
    join-block: uint,
    active: bool,
    total-rides: uint,
    total-earnings: uint
  }
)

;; Vehicle registry: owner, capacity, location, availability, condition
(define-map vehicles uint
  {
    owner: principal,
    capacity: uint,
    location: (string-ascii 64),
    available: bool,
    condition: (string-ascii 32),
    total-rides: uint,
    earnings: uint
  }
)

;; Ride requests: requester, origin, destination, passengers, fare, status
(define-map requests uint
  {
    requester: principal,
    origin: (string-ascii 64),
    destination: (string-ascii 64),
    passengers: uint,
    fare: uint,
    status: (string-ascii 16),
    assigned-vehicle: (optional uint),
    created-block: uint
  }
)

;; DAO proposals: proposer, title, description, votes-for, votes-against, end-block
(define-map proposals uint
  {
    proposer: principal,
    title: (string-ascii 64),
    description: (string-ascii 256),
    votes-for: uint,
    votes-against: uint,
    end-block: uint,
    executed: bool
  }
)

;; Track proposal votes by member
(define-map proposal-votes {proposal-id: uint, member: principal} bool)

;; Vehicle ownership mapping
(define-map vehicle-owner uint principal)

;; Member vehicle count
(define-map member-vehicles principal uint)

;; public functions

;; Join the transport cooperative by staking STX
(define-public (join-cooperative (stake-amount uint))
  (let (
    (member tx-sender)
  )
    (asserts! (>= stake-amount MIN-STAKE) ERR-INSUFFICIENT-STAKE)
    (asserts! (is-none (map-get? members member)) ERR-ALREADY-MEMBER)
    
    (try! (stx-transfer? stake-amount member (as-contract tx-sender)))
    
    (map-set members member
      {
        stake: stake-amount,
        reputation: u100, ;; Starting reputation
        join-block: stacks-block-height,
        active: true,
        total-rides: u0,
        total-earnings: u0
      }
    )
    
    (var-set total-members (+ (var-get total-members) u1))
    (ok true)
  )
)

;; Register a vehicle for shared use
(define-public (register-vehicle (capacity uint) (location (string-ascii 64)) (condition (string-ascii 32)))
  (let (
    (member tx-sender)
    (vehicle-id (+ (var-get total-vehicles) u1))
  )
    (asserts! (is-member member) ERR-NOT-MEMBER)
    (asserts! (> capacity u0) ERR-INVALID-STATUS)
    
    (map-set vehicles vehicle-id
      {
        owner: member,
        capacity: capacity,
        location: location,
        available: true,
        condition: condition,
        total-rides: u0,
        earnings: u0
      }
    )
    
    (map-set vehicle-owner vehicle-id member)
    (map-set member-vehicles member (+ (default-to u0 (map-get? member-vehicles member)) u1))
    
    (var-set total-vehicles vehicle-id)
    (ok vehicle-id)
  )
)

;; Create a ride request
(define-public (create-request (origin (string-ascii 64)) (destination (string-ascii 64)) (passengers uint) (fare uint))
  (let (
    (member tx-sender)
    (request-id (+ (var-get total-requests) u1))
  )
    (asserts! (is-member member) ERR-NOT-MEMBER)
    (asserts! (> passengers u0) ERR-INVALID-STATUS)
    (asserts! (> fare u0) ERR-INVALID-STATUS)
    
    (try! (stx-transfer? fare member (as-contract tx-sender)))
    
    (map-set requests request-id
      {
        requester: member,
        origin: origin,
        destination: destination,
        passengers: passengers,
        fare: fare,
        status: "pending",
        assigned-vehicle: none,
        created-block: stacks-block-height
      }
    )
    
    (var-set total-requests request-id)
    (ok request-id)
  )
)

;; Accept and fulfill a ride request
(define-public (fulfill-request (request-id uint) (vehicle-id uint))
  (let (
    (member tx-sender)
    (request-data (unwrap! (map-get? requests request-id) ERR-REQUEST-NOT-FOUND))
    (vehicle-data (unwrap! (map-get? vehicles vehicle-id) ERR-VEHICLE-NOT-FOUND))
    (fare (get fare request-data))
    (dao-fee (/ fare u10)) ;; 10% DAO fee
    (driver-payment (- fare dao-fee))
  )
    (asserts! (is-member member) ERR-NOT-MEMBER)
    (asserts! (is-eq (get owner vehicle-data) member) ERR-NOT-AUTHORIZED)
    (asserts! (get available vehicle-data) ERR-INVALID-STATUS)
    (asserts! (is-eq (get status request-data) "pending") ERR-INVALID-STATUS)
    (asserts! (>= (get capacity vehicle-data) (get passengers request-data)) ERR-INVALID-STATUS)
    
    ;; Update request status
    (map-set requests request-id
      (merge request-data {
        status: "fulfilled",
        assigned-vehicle: (some vehicle-id)
      })
    )
    
    ;; Update vehicle stats
    (map-set vehicles vehicle-id
      (merge vehicle-data {
        total-rides: (+ (get total-rides vehicle-data) u1),
        earnings: (+ (get earnings vehicle-data) driver-payment)
      })
    )
    
    ;; Update member stats
    (let (
      (member-data (unwrap! (map-get? members member) ERR-NOT-MEMBER))
    )
      (map-set members member
        (merge member-data {
          total-rides: (+ (get total-rides member-data) u1),
          total-earnings: (+ (get total-earnings member-data) driver-payment),
          reputation: (+ (get reputation member-data) u10) ;; Reputation boost
        })
      )
    )
    
    ;; Transfer payment to driver
    (try! (as-contract (stx-transfer? driver-payment tx-sender member)))
    
    ;; Add to total revenue
    (var-set total-revenue (+ (var-get total-revenue) dao-fee))
    
    (ok true)
  )
)

;; Submit a governance proposal
(define-public (submit-proposal (title (string-ascii 64)) (description (string-ascii 256)))
  (let (
    (member tx-sender)
    (proposal-id (+ (var-get total-proposals) u1))
  )
    (asserts! (is-member member) ERR-NOT-MEMBER)
    
    (map-set proposals proposal-id
      {
        proposer: member,
        title: title,
        description: description,
        votes-for: u0,
        votes-against: u0,
        end-block: (+ stacks-block-height PROPOSAL-DURATION),
        executed: false
      }
    )
    
    (var-set total-proposals proposal-id)
    (ok proposal-id)
  )
)

;; Vote on a governance proposal
(define-public (vote-on-proposal (proposal-id uint) (support bool))
  (let (
    (member tx-sender)
    (proposal-data (unwrap! (map-get? proposals proposal-id) ERR-PROPOSAL-NOT-FOUND))
    (member-data (unwrap! (map-get? members member) ERR-NOT-MEMBER))
    (vote-key {proposal-id: proposal-id, member: member})
  )
    (asserts! (is-member member) ERR-NOT-MEMBER)
    (asserts! (<= stacks-block-height (get end-block proposal-data)) ERR-VOTING-ENDED)
    (asserts! (is-none (map-get? proposal-votes vote-key)) ERR-ALREADY-VOTED)
    
    ;; Record the vote
    (map-set proposal-votes vote-key true)
    
    ;; Update proposal vote counts
    (if support
      (map-set proposals proposal-id
        (merge proposal-data {
          votes-for: (+ (get votes-for proposal-data) u1)
        })
      )
      (map-set proposals proposal-id
        (merge proposal-data {
          votes-against: (+ (get votes-against proposal-data) u1)
        })
      )
    )
    
    (ok true)
  )
)

;; Update vehicle availability
(define-public (set-vehicle-availability (vehicle-id uint) (available bool))
  (let (
    (member tx-sender)
    (vehicle-data (unwrap! (map-get? vehicles vehicle-id) ERR-VEHICLE-NOT-FOUND))
  )
    (asserts! (is-eq (get owner vehicle-data) member) ERR-NOT-AUTHORIZED)
    
    (map-set vehicles vehicle-id
      (merge vehicle-data { available: available })
    )
    
    (ok true)
  )
)

;; Distribute revenue to members (simplified version)
(define-public (distribute-revenue)
  (let (
    (total-rev (var-get total-revenue))
    (member-count (var-get total-members))
  )
    (asserts! (is-eq tx-sender (var-get contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (> total-rev u0) ERR-INSUFFICIENT-FUNDS)
    (asserts! (> member-count u0) ERR-INVALID-STATUS)
    
    ;; Reset revenue counter
    (var-set total-revenue u0)
    
    ;; In a real implementation, this would iterate through all members
    ;; For now, we just reset the counter
    (ok true)
  )
)

;; read only functions

;; Check if address is a member
(define-read-only (is-member (address principal))
  (is-some (map-get? members address))
)

;; Get member information
(define-read-only (get-member (address principal))
  (map-get? members address)
)

;; Get vehicle information
(define-read-only (get-vehicle (vehicle-id uint))
  (map-get? vehicles vehicle-id)
)

;; Get request information
(define-read-only (get-request (request-id uint))
  (map-get? requests request-id)
)

;; Get proposal information
(define-read-only (get-proposal (proposal-id uint))
  (map-get? proposals proposal-id)
)

;; Get DAO statistics
(define-read-only (get-dao-stats)
  {
    total-members: (var-get total-members),
    total-vehicles: (var-get total-vehicles),
    total-requests: (var-get total-requests),
    total-proposals: (var-get total-proposals),
    total-revenue: (var-get total-revenue)
  }
)

;; Get available vehicles
(define-read-only (get-available-vehicles)
  ;; In a real implementation, this would return a list of available vehicles
  ;; For now, return total vehicle count
  (var-get total-vehicles)
)

;; Get pending requests
(define-read-only (get-pending-requests)
  ;; In a real implementation, this would return a list of pending requests
  ;; For now, return total request count
  (var-get total-requests)
)

;; Check if member has voted on proposal
(define-read-only (has-voted (proposal-id uint) (member principal))
  (is-some (map-get? proposal-votes {proposal-id: proposal-id, member: member}))
)

;; Get member vehicle count
(define-read-only (get-member-vehicle-count (member principal))
  (default-to u0 (map-get? member-vehicles member))
)

;; private functions

;; Update member reputation (internal function)
(define-private (update-reputation (member principal) (delta int))
  (let (
    (member-data (unwrap! (map-get? members member) ERR-NOT-MEMBER))
    (current-rep (get reputation member-data))
    (new-rep (if (> delta 0) 
               (+ current-rep (to-uint delta))
               (if (> current-rep (to-uint (- delta)))
                 (- current-rep (to-uint (- delta)))
                 u0)
            ))
  )
    (map-set members member
      (merge member-data { reputation: new-rep })
    )
    (ok new-rep)
  )
)

