;; EventDAO - Blockchain Event Management DAO
;; A decentralized autonomous organization for community-run event management

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-member (err u101))
(define-constant err-already-member (err u102))
(define-constant err-event-not-found (err u103))
(define-constant err-invalid-event-status (err u104))
(define-constant err-already-voted (err u105))
(define-constant err-voting-period-ended (err u106))
(define-constant err-insufficient-quorum (err u107))
(define-constant err-event-not-approved (err u108))
(define-constant err-invalid-parameters (err u109))
(define-constant err-member-limit-reached (err u110))

;; Event status constants
(define-constant event-status-proposed u1)
(define-constant event-status-approved u2)
(define-constant event-status-active u3)
(define-constant event-status-completed u4)
(define-constant event-status-cancelled u5)

;; DAO configuration
(define-data-var voting-period uint u1008) ;; ~7 days in blocks
(define-data-var quorum-threshold uint u50) ;; 50% participation required
(define-data-var approval-threshold uint u60) ;; 60% approval required
(define-data-var max-members uint u100) ;; Maximum DAO members
(define-data-var member-count uint u1) ;; Start with contract owner as member
(define-data-var event-counter uint u0)

;; Data structures
(define-map dao-members principal bool)
(define-map events uint {
  id: uint,
  name: (string-ascii 100),
  description: (string-ascii 500),
  location: (string-ascii 200),
  date: uint,
  funding-required: uint,
  organizer: principal,
  status: uint,
  votes-for: uint,
  votes-against: uint,
  total-voters: uint,
  created-at: uint,
  voting-ends-at: uint
})

(define-map event-votes { event-id: uint, voter: principal } bool)
(define-map member-voting-power principal uint)

;; Initialize contract with owner as first member
(map-set dao-members contract-owner true)
(map-set member-voting-power contract-owner u1)

;; Read-only functions
(define-read-only (get-member-count)
  (var-get member-count)
)

(define-read-only (is-dao-member (user principal))
  (default-to false (map-get? dao-members user))
)

(define-read-only (get-event-details (event-id uint))
  (map-get? events event-id)
)

(define-read-only (get-voting-power (user principal))
  (default-to u0 (map-get? member-voting-power user))
)

(define-read-only (has-voted (event-id uint) (voter principal))
  (is-some (map-get? event-votes { event-id: event-id, voter: voter }))
)

(define-read-only (get-vote (event-id uint) (voter principal))
  (map-get? event-votes { event-id: event-id, voter: voter })
)

(define-read-only (get-dao-config)
  {
    voting-period: (var-get voting-period),
    quorum-threshold: (var-get quorum-threshold),
    approval-threshold: (var-get approval-threshold),
    max-members: (var-get max-members),
    member-count: (var-get member-count),
    event-counter: (var-get event-counter)
  }
)

(define-read-only (calculate-voting-results (event-id uint))
  (match (get-event-details event-id)
    event-data
    (let (
      (total-members (var-get member-count))
      (participation-rate (/ (* (get total-voters event-data) u100) total-members))
      (approval-rate (if (> (get total-voters event-data) u0)
                      (/ (* (get votes-for event-data) u100) (get total-voters event-data))
                      u0))
      (meets-quorum (>= participation-rate (var-get quorum-threshold)))
      (meets-approval (>= approval-rate (var-get approval-threshold)))
    )
    {
      participation-rate: participation-rate,
      approval-rate: approval-rate,
      meets-quorum: meets-quorum,
      meets-approval: meets-approval,
      can-be-approved: (and meets-quorum meets-approval)
    })
    { participation-rate: u0, approval-rate: u0, meets-quorum: false, meets-approval: false, can-be-approved: false }
  )
)

;; Private functions
(define-private (is-voting-active (event-id uint))
  (match (get-event-details event-id)
    event-data
    (and 
      (is-eq (get status event-data) event-status-proposed)
      (< stacks-block-height (get voting-ends-at event-data))
    )
    false
  )
)

;; Public functions

;; Add new DAO member (only existing members can add)
(define-public (add-member (new-member principal))
  (begin
    (asserts! (is-dao-member tx-sender) err-not-member)
    (asserts! (not (is-dao-member new-member)) err-already-member)
    (asserts! (< (var-get member-count) (var-get max-members)) err-member-limit-reached)
    
    (map-set dao-members new-member true)
    (map-set member-voting-power new-member u1)
    (var-set member-count (+ (var-get member-count) u1))
    (ok true)
  )
)

;; Remove DAO member (only owner can remove)
(define-public (remove-member (member principal))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-dao-member member) err-not-member)
    (asserts! (not (is-eq member contract-owner)) err-invalid-parameters) ;; Cannot remove owner
    
    (map-delete dao-members member)
    (map-delete member-voting-power member)
    (var-set member-count (- (var-get member-count) u1))
    (ok true)
  )
)

;; Propose new event
(define-public (propose-event 
  (name (string-ascii 100))
  (description (string-ascii 500))
  (location (string-ascii 200))
  (date uint)
  (funding-required uint)
)
  (let (
    (event-id (+ (var-get event-counter) u1))
    (voting-ends-at (+ stacks-block-height (var-get voting-period)))
  )
    (asserts! (is-dao-member tx-sender) err-not-member)
    (asserts! (> (len name) u0) err-invalid-parameters)
    (asserts! (> date stacks-block-height) err-invalid-parameters)
    
    (map-set events event-id {
      id: event-id,
      name: name,
      description: description,
      location: location,
      date: date,
      funding-required: funding-required,
      organizer: tx-sender,
      status: event-status-proposed,
      votes-for: u0,
      votes-against: u0,
      total-voters: u0,
      created-at: stacks-block-height,
      voting-ends-at: voting-ends-at
    })
    
    (var-set event-counter event-id)
    (ok event-id)
  )
)

;; Vote on event proposal
(define-public (vote-on-event (event-id uint) (vote-for bool))
  (let (
    (event-data (unwrap! (get-event-details event-id) err-event-not-found))
    (voter-power (get-voting-power tx-sender))
  )
    (asserts! (is-dao-member tx-sender) err-not-member)
    (asserts! (is-voting-active event-id) err-voting-period-ended)
    (asserts! (not (has-voted event-id tx-sender)) err-already-voted)
    
    ;; Record the vote
    (map-set event-votes { event-id: event-id, voter: tx-sender } vote-for)
    
    ;; Update vote counts
    (map-set events event-id
      (merge event-data {
        votes-for: (if vote-for 
                    (+ (get votes-for event-data) voter-power) 
                    (get votes-for event-data)),
        votes-against: (if vote-for 
                        (get votes-against event-data) 
                        (+ (get votes-against event-data) voter-power)),
        total-voters: (+ (get total-voters event-data) u1)
      })
    )
    
    (ok true)
  )
)

;; Execute approved event (move to active status)
(define-public (execute-event (event-id uint))
  (let (
    (event-data (unwrap! (get-event-details event-id) err-event-not-found))
    (voting-results (calculate-voting-results event-id))
  )
    (asserts! (is-dao-member tx-sender) err-not-member)
    (asserts! (is-eq (get status event-data) event-status-proposed) err-invalid-event-status)
    (asserts! (>= stacks-block-height (get voting-ends-at event-data)) err-voting-period-ended)
    (asserts! (get can-be-approved voting-results) err-event-not-approved)
    
    (map-set events event-id
      (merge event-data { status: event-status-approved })
    )
    
    (ok true)
  )
)

;; Activate approved event
(define-public (activate-event (event-id uint))
  (let (
    (event-data (unwrap! (get-event-details event-id) err-event-not-found))
  )
    (asserts! (or (is-eq tx-sender (get organizer event-data)) (is-eq tx-sender contract-owner)) err-not-member)
    (asserts! (is-eq (get status event-data) event-status-approved) err-invalid-event-status)
    
    (map-set events event-id
      (merge event-data { status: event-status-active })
    )
    
    (ok true)
  )
)

;; Complete event
(define-public (complete-event (event-id uint))
  (let (
    (event-data (unwrap! (get-event-details event-id) err-event-not-found))
  )
    (asserts! (or (is-eq tx-sender (get organizer event-data)) (is-eq tx-sender contract-owner)) err-not-member)
    (asserts! (is-eq (get status event-data) event-status-active) err-invalid-event-status)
    
    (map-set events event-id
      (merge event-data { status: event-status-completed })
    )
    
    (ok true)
  )
)

;; Cancel event
(define-public (cancel-event (event-id uint))
  (let (
    (event-data (unwrap! (get-event-details event-id) err-event-not-found))
  )
    (asserts! (or (is-eq tx-sender (get organizer event-data)) (is-eq tx-sender contract-owner)) err-not-member)
    (asserts! (or (is-eq (get status event-data) event-status-proposed) 
                 (is-eq (get status event-data) event-status-approved)
                 (is-eq (get status event-data) event-status-active)) err-invalid-event-status)
    
    (map-set events event-id
      (merge event-data { status: event-status-cancelled })
    )
    
    (ok true)
  )
)

;; Update DAO configuration (owner only)
(define-public (update-dao-config 
  (new-voting-period uint)
  (new-quorum-threshold uint)
  (new-approval-threshold uint)
  (new-max-members uint)
)
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (> new-voting-period u0) err-invalid-parameters)
    (asserts! (<= new-quorum-threshold u100) err-invalid-parameters)
    (asserts! (<= new-approval-threshold u100) err-invalid-parameters)
    (asserts! (>= new-max-members (var-get member-count)) err-invalid-parameters)
    
    (var-set voting-period new-voting-period)
    (var-set quorum-threshold new-quorum-threshold)
    (var-set approval-threshold new-approval-threshold)
    (var-set max-members new-max-members)
    
    (ok true)
  )
)

;; title: event-dao
;; version:
;; summary:
;; description:

;; traits
;;

;; token definitions
;;

;; constants
;;

;; data vars
;;

;; data maps
;;

;; public functions
;;

;; read only functions
;;

;; private functions
;;

