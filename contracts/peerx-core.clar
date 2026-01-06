;; PeerX - Blockchain Research Peer Review System
;; A decentralized platform for transparent, verifiable scholarly peer review

;; Constants
(define-constant CONTRACT-OWNER tx-sender)
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-PAPER-NOT-FOUND (err u101))
(define-constant ERR-REVIEWER-NOT-FOUND (err u102))
(define-constant ERR-REVIEW-NOT-FOUND (err u103))
(define-constant ERR-ALREADY-REGISTERED (err u104))
(define-constant ERR-INVALID-STATUS (err u105))
(define-constant ERR-INVALID-RATING (err u106))
(define-constant ERR-ALREADY-REVIEWED (err u107))
(define-constant ERR-NOT-ASSIGNED (err u108))
(define-constant ERR-PAPER-NOT-PENDING (err u109))
(define-constant ERR-CONTRACT-PAUSED (err u110))
(define-constant ERR-INVALID-PARAMETER (err u111))
(define-constant ERR-INSUFFICIENT-REPUTATION (err u112))

;; Data Variables
(define-data-var paper-id-nonce uint u0)
(define-data-var review-id-nonce uint u0)
(define-data-var contract-paused bool false)
(define-data-var min-reviewer-reputation uint u50)
(define-data-var review-reward-amount uint u100)

;; Data Maps

;; Paper storage: maps paper-id to paper details
(define-map papers
  { paper-id: uint }
  {
    author: principal,
    title: (string-ascii 256),
    abstract: (string-utf8 1000),
    ipfs-hash: (string-ascii 64),
    field: (string-ascii 128),
    status: (string-ascii 32),
    submission-block: uint,
    total-reviews: uint,
    average-rating: uint
  }
)

;; Reviewer profiles: maps principal to reviewer data
(define-map reviewers
  { reviewer: principal }
  {
    name: (string-utf8 128),
    credentials: (string-utf8 256),
    specialization: (string-utf8 256),
    registration-block: uint,
    total-reviews-completed: uint,
    reputation-score: uint,
    is-verified: bool
  }
)

;; Reviews: maps review-id to review details
(define-map reviews
  { review-id: uint }
  {
    paper-id: uint,
    reviewer: principal,
    rating: uint,
    comments: (string-utf8 2000),
    recommendation: (string-ascii 64),
    submission-block: uint,
    is-verified: bool,
    helpful-votes: uint
  }
)

;; Review assignments: tracks which reviewers are assigned to which papers
(define-map review-assignments
  { paper-id: uint, reviewer: principal }
  { assigned: bool, completed: bool }
)

;; Paper reviews: maps paper-id and reviewer to review-id
(define-map paper-reviewer-map
  { paper-id: uint, reviewer: principal }
  { review-id: uint }
)

;; Reputation history: tracks reputation changes
(define-map reputation-history
  { reviewer: principal, entry-id: uint }
  {
    change: int,
    reason: (string-ascii 128),
    block-height: uint
  }
)

;; Helper function to check if contract is paused
(define-read-only (is-contract-paused)
  (var-get contract-paused)
)

;; Helper function to check if caller is contract owner
(define-private (is-contract-owner)
  (is-eq tx-sender CONTRACT-OWNER)
)

;; ============================================
;; PAPER MANAGEMENT FUNCTIONS
;; ============================================

;; Submit a new research paper
(define-public (submit-paper (title (string-ascii 256)) 
                             (abstract (string-utf8 1000)) 
                             (ipfs-hash (string-ascii 64))
                             (field (string-ascii 128)))
  (let
    (
      (new-paper-id (+ (var-get paper-id-nonce) u1))
    )
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (> (len title) u0) ERR-INVALID-PARAMETER)
    (asserts! (> (len ipfs-hash) u0) ERR-INVALID-PARAMETER)
    
    (map-set papers
      { paper-id: new-paper-id }
      {
        author: tx-sender,
        title: title,
        abstract: abstract,
        ipfs-hash: ipfs-hash,
        field: field,
        status: "pending",
        submission-block: stacks-block-height,
        total-reviews: u0,
        average-rating: u0
      }
    )
    
    (var-set paper-id-nonce new-paper-id)
    (ok new-paper-id)
  )
)

;; Get paper details
(define-read-only (get-paper (paper-id uint))
  (map-get? papers { paper-id: paper-id })
)

;; Update paper status (only author or contract owner)
(define-public (update-paper-status (paper-id uint) (new-status (string-ascii 32)))
  (let
    (
      (paper (unwrap! (map-get? papers { paper-id: paper-id }) ERR-PAPER-NOT-FOUND))
    )
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (or (is-eq tx-sender (get author paper)) (is-contract-owner)) ERR-NOT-AUTHORIZED)
    
    (map-set papers
      { paper-id: paper-id }
      (merge paper { status: new-status })
    )
    (ok true)
  )
)

;; Get total number of papers submitted
(define-read-only (get-total-papers)
  (ok (var-get paper-id-nonce))
)

;; Get papers by author
(define-read-only (get-paper-author (paper-id uint))
  (ok (get author (unwrap! (map-get? papers { paper-id: paper-id }) ERR-PAPER-NOT-FOUND)))
)

;; ============================================
;; REVIEWER MANAGEMENT FUNCTIONS
;; ============================================

;; Register as a reviewer
(define-public (register-reviewer (name (string-utf8 128))
                                  (credentials (string-utf8 256))
                                  (specialization (string-utf8 256)))
  (begin
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (is-none (map-get? reviewers { reviewer: tx-sender })) ERR-ALREADY-REGISTERED)
    (asserts! (> (len name) u0) ERR-INVALID-PARAMETER)
    
    (map-set reviewers
      { reviewer: tx-sender }
      {
        name: name,
        credentials: credentials,
        specialization: specialization,
        registration-block: stacks-block-height,
        total-reviews-completed: u0,
        reputation-score: u50,
        is-verified: false
      }
    )
    (ok true)
  )
)

;; Get reviewer profile
(define-read-only (get-reviewer (reviewer principal))
  (map-get? reviewers { reviewer: reviewer })
)

;; Verify a reviewer (only contract owner)
(define-public (verify-reviewer (reviewer principal))
  (let
    (
      (reviewer-data (unwrap! (map-get? reviewers { reviewer: reviewer }) ERR-REVIEWER-NOT-FOUND))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    (map-set reviewers
      { reviewer: reviewer }
      (merge reviewer-data { is-verified: true })
    )
    (ok true)
  )
)

;; Update reviewer reputation
(define-private (update-reviewer-reputation (reviewer principal) (change int) (reason (string-ascii 128)))
  (let
    (
      (reviewer-data (unwrap! (map-get? reviewers { reviewer: reviewer }) ERR-REVIEWER-NOT-FOUND))
      (current-reputation (get reputation-score reviewer-data))
      (new-reputation (if (< change 0)
                         (if (> (to-uint (- 0 change)) current-reputation)
                           u0
                           (- current-reputation (to-uint (- 0 change))))
                         (+ current-reputation (to-uint change))))
    )
    (map-set reviewers
      { reviewer: reviewer }
      (merge reviewer-data { reputation-score: new-reputation })
    )
    (ok new-reputation)
  )
)

;; Check if reviewer is verified
(define-read-only (is-reviewer-verified (reviewer principal))
  (match (map-get? reviewers { reviewer: reviewer })
    reviewer-data (ok (get is-verified reviewer-data))
    (ok false)
  )
)

;; ============================================
;; REVIEW ASSIGNMENT FUNCTIONS
;; ============================================

;; Assign a reviewer to a paper (only paper author or contract owner)
(define-public (assign-reviewer (paper-id uint) (reviewer principal))
  (let
    (
      (paper (unwrap! (map-get? papers { paper-id: paper-id }) ERR-PAPER-NOT-FOUND))
      (reviewer-data (unwrap! (map-get? reviewers { reviewer: reviewer }) ERR-REVIEWER-NOT-FOUND))
    )
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (or (is-eq tx-sender (get author paper)) (is-contract-owner)) ERR-NOT-AUTHORIZED)
    (asserts! (get is-verified reviewer-data) ERR-NOT-AUTHORIZED)
    
    (map-set review-assignments
      { paper-id: paper-id, reviewer: reviewer }
      { assigned: true, completed: false }
    )
    (ok true)
  )
)

;; Check if reviewer is assigned to paper
(define-read-only (is-reviewer-assigned (paper-id uint) (reviewer principal))
  (match (map-get? review-assignments { paper-id: paper-id, reviewer: reviewer })
    assignment-data (ok (get assigned assignment-data))
    (ok false)
  )
)

;; ============================================
;; REVIEW SUBMISSION FUNCTIONS
;; ============================================

;; Submit a review for a paper
(define-public (submit-review (paper-id uint)
                              (rating uint)
                              (comments (string-utf8 2000))
                              (recommendation (string-ascii 64)))
  (let
    (
      (new-review-id (+ (var-get review-id-nonce) u1))
      (paper (unwrap! (map-get? papers { paper-id: paper-id }) ERR-PAPER-NOT-FOUND))
      (reviewer-data (unwrap! (map-get? reviewers { reviewer: tx-sender }) ERR-REVIEWER-NOT-FOUND))
      (assignment (unwrap! (map-get? review-assignments { paper-id: paper-id, reviewer: tx-sender }) ERR-NOT-ASSIGNED))
      (existing-review (map-get? paper-reviewer-map { paper-id: paper-id, reviewer: tx-sender }))
    )
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (<= rating u100) ERR-INVALID-RATING)
    (asserts! (get assigned assignment) ERR-NOT-ASSIGNED)
    (asserts! (is-none existing-review) ERR-ALREADY-REVIEWED)
    (asserts! (get is-verified reviewer-data) ERR-NOT-AUTHORIZED)
    
    ;; Create the review
    (map-set reviews
      { review-id: new-review-id }
      {
        paper-id: paper-id,
        reviewer: tx-sender,
        rating: rating,
        comments: comments,
        recommendation: recommendation,
        submission-block: stacks-block-height,
        is-verified: true,
        helpful-votes: u0
      }
    )
    
    ;; Map paper and reviewer to review-id
    (map-set paper-reviewer-map
      { paper-id: paper-id, reviewer: tx-sender }
      { review-id: new-review-id }
    )
    
    ;; Update assignment status
    (map-set review-assignments
      { paper-id: paper-id, reviewer: tx-sender }
      { assigned: true, completed: true }
    )
    
    ;; Update paper statistics
    (let
      (
        (current-total-reviews (get total-reviews paper))
        (current-avg-rating (get average-rating paper))
        (new-total-reviews (+ current-total-reviews u1))
        (new-avg-rating (/ (+ (* current-avg-rating current-total-reviews) rating) new-total-reviews))
      )
      (map-set papers
        { paper-id: paper-id }
        (merge paper {
          total-reviews: new-total-reviews,
          average-rating: new-avg-rating
        })
      )
    )
    
    ;; Update reviewer stats
    (map-set reviewers
      { reviewer: tx-sender }
      (merge reviewer-data {
        total-reviews-completed: (+ (get total-reviews-completed reviewer-data) u1)
      })
    )
    
    ;; Increment reputation for completing review
    (unwrap! (update-reviewer-reputation tx-sender 5 "Review completed") ERR-NOT-AUTHORIZED)
    
    (var-set review-id-nonce new-review-id)
    (ok new-review-id)
  )
)

;; Get review details
(define-read-only (get-review (review-id uint))
  (map-get? reviews { review-id: review-id })
)

;; Get review by paper and reviewer
(define-read-only (get-review-by-paper-reviewer (paper-id uint) (reviewer principal))
  (match (map-get? paper-reviewer-map { paper-id: paper-id, reviewer: reviewer })
    mapping (map-get? reviews { review-id: (get review-id mapping) })
    none
  )
)

;; Get total number of reviews
(define-read-only (get-total-reviews)
  (ok (var-get review-id-nonce))
)

;; ============================================
;; REPUTATION SYSTEM FUNCTIONS
;; ============================================

;; Vote on review helpfulness (increases reviewer reputation)
(define-public (vote-review-helpful (review-id uint))
  (let
    (
      (review (unwrap! (map-get? reviews { review-id: review-id }) ERR-REVIEW-NOT-FOUND))
      (reviewer (get reviewer review))
    )
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    
    ;; Update helpful votes count
    (map-set reviews
      { review-id: review-id }
      (merge review { helpful-votes: (+ (get helpful-votes review) u1) })
    )
    
    ;; Increase reviewer reputation
    (unwrap! (update-reviewer-reputation reviewer 2 "Helpful review vote") ERR-NOT-AUTHORIZED)
    
    (ok true)
  )
)

;; Award bonus reputation (only contract owner)
(define-public (award-reputation (reviewer principal) (amount uint) (reason (string-ascii 128)))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (unwrap! (update-reviewer-reputation reviewer (to-int amount) reason) ERR-REVIEWER-NOT-FOUND)
    (ok true)
  )
)

;; Penalize reviewer reputation (only contract owner)
(define-public (penalize-reputation (reviewer principal) (amount uint) (reason (string-ascii 128)))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (unwrap! (update-reviewer-reputation reviewer (- 0 (to-int amount)) reason) ERR-REVIEWER-NOT-FOUND)
    (ok true)
  )
)

;; Get reviewer reputation score
(define-read-only (get-reviewer-reputation (reviewer principal))
  (match (map-get? reviewers { reviewer: reviewer })
    reviewer-data (ok (get reputation-score reviewer-data))
    ERR-REVIEWER-NOT-FOUND
  )
)

;; ============================================
;; DISPUTE RESOLUTION FUNCTIONS
;; ============================================

;; Dispute a review (paper author can dispute)
(define-public (dispute-review (review-id uint) (dispute-reason (string-utf8 500)))
  (let
    (
      (review (unwrap! (map-get? reviews { review-id: review-id }) ERR-REVIEW-NOT-FOUND))
      (paper-id (get paper-id review))
      (paper (unwrap! (map-get? papers { paper-id: paper-id }) ERR-PAPER-NOT-FOUND))
    )
    (asserts! (not (var-get contract-paused)) ERR-CONTRACT-PAUSED)
    (asserts! (is-eq tx-sender (get author paper)) ERR-NOT-AUTHORIZED)
    
    ;; Mark review as unverified pending dispute resolution
    (map-set reviews
      { review-id: review-id }
      (merge review { is-verified: false })
    )
    
    (ok true)
  )
)

;; Resolve dispute (only contract owner)
(define-public (resolve-dispute (review-id uint) (uphold-review bool))
  (let
    (
      (review (unwrap! (map-get? reviews { review-id: review-id }) ERR-REVIEW-NOT-FOUND))
    )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    (if uphold-review
      ;; Uphold the review - mark as verified
      (begin
        (map-set reviews
          { review-id: review-id }
          (merge review { is-verified: true })
        )
        (ok true)
      )
      ;; Reject the review - penalize reviewer
      (begin
        (unwrap! (update-reviewer-reputation (get reviewer review) -10 "Dispute upheld") ERR-REVIEWER-NOT-FOUND)
        (ok false)
      )
    )
  )
)

;; ============================================
;; ADMINISTRATIVE FUNCTIONS
;; ============================================

;; Pause contract (emergency stop)
(define-public (pause-contract)
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (var-set contract-paused true)
    (ok true)
  )
)

;; Unpause contract
(define-public (unpause-contract)
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (var-set contract-paused false)
    (ok true)
  )
)

;; Update minimum reviewer reputation
(define-public (set-min-reviewer-reputation (new-min uint))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (var-set min-reviewer-reputation new-min)
    (ok true)
  )
)

;; Get minimum reviewer reputation
(define-read-only (get-min-reviewer-reputation)
  (ok (var-get min-reviewer-reputation))
)

;; Update review reward amount
(define-public (set-review-reward-amount (new-amount uint))
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (var-set review-reward-amount new-amount)
    (ok true)
  )
)

;; Get review reward amount
(define-read-only (get-review-reward-amount)
  (ok (var-get review-reward-amount))
)

;; Get contract owner
(define-read-only (get-contract-owner)
  (ok CONTRACT-OWNER)
)

;; title: peerx-core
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

