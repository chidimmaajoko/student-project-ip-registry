;; Ownership Verifier Contract
;; Confirms rightful ownership during disputes or claims
;; Provides verification and validation mechanisms for project ownership

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u200))
(define-constant err-not-found (err u201))
(define-constant err-dispute-exists (err u202))
(define-constant err-invalid-evidence (err u203))
(define-constant err-dispute-not-found (err u204))
(define-constant err-already-resolved (err u205))
(define-constant err-invalid-claimant (err u206))
(define-constant err-invalid-status (err u207))

;; Data Variables
(define-data-var total-verifications uint u0)
(define-data-var total-disputes uint u0)
(define-data-var verifier-active bool true)

;; Data Maps

;; Ownership verification records
(define-map verification-records
  { verification-id: uint }
  {
    project-hash: (buff 32),
    claimed-owner: principal,
    verifier: principal,
    verification-result: bool,
    verification-timestamp: uint,
    evidence-hash: (optional (buff 32)),
    notes: (string-utf8 500)
  }
)

;; Dispute records for ownership challenges
(define-map disputes
  { dispute-id: uint }
  {
    project-hash: (buff 32),
    original-owner: principal,
    challenger: principal,
    filed-at: uint,
    status: (string-ascii 20),
    resolution: (optional (string-utf8 500)),
    resolved-at: (optional uint),
    resolved-by: (optional principal)
  }
)

;; Mapping project hash to verification IDs
(define-map hash-verifications
  { project-hash: (buff 32), index: uint }
  { verification-id: uint }
)

;; Counter for verifications per hash
(define-map hash-verification-count
  { project-hash: (buff 32) }
  { count: uint }
)

;; Mapping project hash to dispute IDs
(define-map hash-disputes
  { project-hash: (buff 32) }
  { dispute-id: uint }
)

;; Evidence submissions for disputes
(define-map dispute-evidence
  { dispute-id: uint, submitter: principal }
  {
    evidence-hash: (buff 32),
    submitted-at: uint,
    description: (string-utf8 300)
  }
)

;; Ownership history tracking
(define-map ownership-history
  { project-hash: (buff 32), timestamp: uint }
  {
    owner: principal,
    event-type: (string-ascii 30),
    block-height: uint
  }
)

;; Private Functions

;; Validate evidence hash
(define-private (is-valid-evidence (evidence (buff 32)))
  (> (len evidence) u0)
)

;; Get next verification ID
(define-private (get-next-verification-id)
  (let
    ((current-total (var-get total-verifications)))
    (+ current-total u1)
  )
)

;; Get next dispute ID
(define-private (get-next-dispute-id)
  (let
    ((current-total (var-get total-disputes)))
    (+ current-total u1)
  )
)

;; Increment hash verification count
(define-private (increment-verification-count (project-hash (buff 32)))
  (let
    ((current-count (default-to u0 (get count (map-get? hash-verification-count { project-hash: project-hash })))))
    (map-set hash-verification-count
      { project-hash: project-hash }
      { count: (+ current-count u1) }
    )
    (+ current-count u1)
  )
)

;; Check if dispute is pending
(define-private (is-dispute-pending (status (string-ascii 20)))
  (or (is-eq status "pending") (is-eq status "under-review"))
)

;; Public Functions

;; Verify ownership of a project
(define-public (verify-ownership
  (project-hash (buff 32))
  (claimed-owner principal)
  (evidence-hash (optional (buff 32)))
  (notes (string-utf8 500))
  (verification-result bool)
)
  (let
    (
      (verification-id (get-next-verification-id))
      (verifier tx-sender)
      (timestamp stacks-block-height)
    )
    ;; Validations
    (asserts! (var-get verifier-active) err-unauthorized)
    (asserts! (> (len project-hash) u0) err-not-found)
    
    ;; Store verification record
    (map-set verification-records
      { verification-id: verification-id }
      {
        project-hash: project-hash,
        claimed-owner: claimed-owner,
        verifier: verifier,
        verification-result: verification-result,
        verification-timestamp: timestamp,
        evidence-hash: evidence-hash,
        notes: notes
      }
    )
    
    ;; Track verification by hash
    (let
      ((hash-index (increment-verification-count project-hash)))
      (map-set hash-verifications
        { project-hash: project-hash, index: (- hash-index u1) }
        { verification-id: verification-id }
      )
    )
    
    ;; Record in ownership history
    (map-set ownership-history
      { project-hash: project-hash, timestamp: stacks-block-height }
      {
        owner: claimed-owner,
        event-type: "verification",
        block-height: stacks-block-height
      }
    )
    
    ;; Increment total verifications
    (var-set total-verifications verification-id)
    
    (ok verification-id)
  )
)

;; File a dispute for ownership
(define-public (file-dispute
  (project-hash (buff 32))
  (original-owner principal)
  (evidence-hash (buff 32))
  (description (string-utf8 300))
)
  (let
    (
      (dispute-id (get-next-dispute-id))
      (challenger tx-sender)
      (current-height stacks-block-height)
    )
    ;; Validations
    (asserts! (var-get verifier-active) err-unauthorized)
    (asserts! (> (len project-hash) u0) err-not-found)
    (asserts! (is-valid-evidence evidence-hash) err-invalid-evidence)
    (asserts! (not (is-eq challenger original-owner)) err-invalid-claimant)
    
    ;; Check if dispute already exists for this hash
    (asserts! (is-none (map-get? hash-disputes { project-hash: project-hash })) err-dispute-exists)
    
    ;; Create dispute record
    (map-set disputes
      { dispute-id: dispute-id }
      {
        project-hash: project-hash,
        original-owner: original-owner,
        challenger: challenger,
        filed-at: current-height,
        status: "pending",
        resolution: none,
        resolved-at: none,
        resolved-by: none
      }
    )
    
    ;; Map hash to dispute
    (map-set hash-disputes
      { project-hash: project-hash }
      { dispute-id: dispute-id }
    )
    
    ;; Store initial evidence
    (map-set dispute-evidence
      { dispute-id: dispute-id, submitter: challenger }
      {
        evidence-hash: evidence-hash,
        submitted-at: current-height,
        description: description
      }
    )
    
    ;; Increment total disputes
    (var-set total-disputes dispute-id)
    
    (ok dispute-id)
  )
)

;; Submit additional evidence to a dispute
(define-public (submit-evidence
  (dispute-id uint)
  (evidence-hash (buff 32))
  (description (string-utf8 300))
)
  (let
    (
      (dispute (unwrap! (map-get? disputes { dispute-id: dispute-id }) err-dispute-not-found))
      (submitter tx-sender)
    )
    ;; Validations
    (asserts! (is-valid-evidence evidence-hash) err-invalid-evidence)
    (asserts! (is-dispute-pending (get status dispute)) err-already-resolved)
    
    ;; Only involved parties can submit evidence
    (asserts! 
      (or 
        (is-eq submitter (get original-owner dispute))
        (is-eq submitter (get challenger dispute))
      )
      err-unauthorized
    )
    
    ;; Store evidence
    (map-set dispute-evidence
      { dispute-id: dispute-id, submitter: submitter }
      {
        evidence-hash: evidence-hash,
        submitted-at: stacks-block-height,
        description: description
      }
    )
    
    (ok true)
  )
)

;; Resolve a dispute
(define-public (resolve-dispute
  (dispute-id uint)
  (resolution (string-utf8 500))
  (winner principal)
)
  (let
    (
      (dispute (unwrap! (map-get? disputes { dispute-id: dispute-id }) err-dispute-not-found))
      (resolver tx-sender)
    )
    ;; Validations
    (asserts! (is-dispute-pending (get status dispute)) err-already-resolved)
    
    ;; Winner must be one of the parties
    (asserts!
      (or
        (is-eq winner (get original-owner dispute))
        (is-eq winner (get challenger dispute))
      )
      err-invalid-claimant
    )
    
    ;; Update dispute with resolution
    (map-set disputes
      { dispute-id: dispute-id }
      (merge dispute {
        status: "resolved",
        resolution: (some resolution),
        resolved-at: (some stacks-block-height),
        resolved-by: (some resolver)
      })
    )
    
    ;; Record in ownership history
    (map-set ownership-history
      { project-hash: (get project-hash dispute), timestamp: stacks-block-height }
      {
        owner: winner,
        event-type: "dispute-resolved",
        block-height: stacks-block-height
      }
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get verification record
(define-read-only (get-verification (verification-id uint))
  (ok (map-get? verification-records { verification-id: verification-id }))
)

;; Get dispute information
(define-read-only (get-dispute (dispute-id uint))
  (ok (map-get? disputes { dispute-id: dispute-id }))
)

;; Get dispute by project hash
(define-read-only (get-dispute-by-hash (project-hash (buff 32)))
  (ok (map-get? hash-disputes { project-hash: project-hash }))
)

;; Get evidence for a dispute
(define-read-only (get-evidence (dispute-id uint) (submitter principal))
  (ok (map-get? dispute-evidence { dispute-id: dispute-id, submitter: submitter }))
)

;; Get verification count for a hash
(define-read-only (get-verification-count (project-hash (buff 32)))
  (ok (default-to u0 (get count (map-get? hash-verification-count { project-hash: project-hash }))))
)

;; Get verification at index for a hash
(define-read-only (get-verification-at-index (project-hash (buff 32)) (index uint))
  (ok (map-get? hash-verifications { project-hash: project-hash, index: index }))
)

;; Get ownership history
(define-read-only (get-ownership-history (project-hash (buff 32)) (timestamp uint))
  (ok (map-get? ownership-history { project-hash: project-hash, timestamp: timestamp }))
)

;; Get total verifications
(define-read-only (get-total-verifications)
  (ok (var-get total-verifications))
)

;; Get total disputes
(define-read-only (get-total-disputes)
  (ok (var-get total-disputes))
)

;; Check if verifier is active
(define-read-only (is-verifier-active)
  (ok (var-get verifier-active))
)

;; Validate ownership claim
(define-read-only (validate-claim
  (project-hash (buff 32))
  (claimant principal)
)
  (let
    ((dispute (map-get? hash-disputes { project-hash: project-hash })))
    (match dispute
      disp-data
        (let
          ((dispute-details (map-get? disputes { dispute-id: (get dispute-id disp-data) })))
          (match dispute-details
            details 
              (ok (and
                (is-eq (get status details) "resolved")
                (match (get resolved-by details)
                  resolver (is-eq claimant resolver)
                  false
                )
              ))
            (ok false)
          )
        )
      (ok true)
    )
  )
)

;; title: ownership-verifier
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

