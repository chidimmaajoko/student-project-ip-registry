;; IP Registry Contract
;; Stores project hashes and owner identities on-chain
;; Provides immutable timestamping and ownership records for student projects

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-unauthorized (err u100))
(define-constant err-already-registered (err u101))
(define-constant err-not-found (err u102))
(define-constant err-invalid-hash (err u103))
(define-constant err-invalid-title (err u104))
(define-constant err-invalid-description (err u105))
(define-constant err-owner-mismatch (err u106))

;; Data Variables
(define-data-var total-projects uint u0)
(define-data-var registry-active bool true)

;; Data Maps
;; Main project registry mapping project-id to project details
(define-map projects
  { project-id: uint }
  {
    project-hash: (buff 32),
    owner: principal,
    title: (string-ascii 100),
    description: (string-utf8 500),
    registration-height: uint,
    registration-timestamp: uint,
    metadata-uri: (optional (string-ascii 256)),
    is-active: bool
  }
)

;; Mapping from project hash to project ID for quick lookups
(define-map hash-to-project
  { project-hash: (buff 32) }
  { project-id: uint }
)

;; Mapping to track all projects by an owner
(define-map owner-projects
  { owner: principal, index: uint }
  { project-id: uint }
)

;; Counter for projects per owner
(define-map owner-project-count
  { owner: principal }
  { count: uint }
)

;; Project co-contributors tracking
(define-map project-contributors
  { project-id: uint, contributor: principal }
  { added-at: uint, role: (string-ascii 50) }
)

;; Private Functions

;; Validate project hash is not empty
(define-private (is-valid-hash (hash (buff 32)))
  (> (len hash) u0)
)

;; Validate title is not empty
(define-private (is-valid-title (title (string-ascii 100)))
  (> (len title) u0)
)

;; Validate description is not empty
(define-private (is-valid-description (desc (string-utf8 500)))
  (> (len desc) u0)
)

;; Get next project ID
(define-private (get-next-project-id)
  (let
    ((current-total (var-get total-projects)))
    (+ current-total u1)
  )
)

;; Increment owner's project count
(define-private (increment-owner-count (owner principal))
  (let
    ((current-count (default-to u0 (get count (map-get? owner-project-count { owner: owner })))))
    (map-set owner-project-count
      { owner: owner }
      { count: (+ current-count u1) }
    )
    (+ current-count u1)
  )
)

;; Public Functions

;; Register a new project
(define-public (register-project 
  (project-hash (buff 32))
  (title (string-ascii 100))
  (description (string-utf8 500))
  (metadata-uri (optional (string-ascii 256)))
)
  (let
    (
      (project-id (get-next-project-id))
      (caller tx-sender)
      (current-height stacks-block-height)
      (timestamp stacks-block-height)
    )
    ;; Validations
    (asserts! (var-get registry-active) err-unauthorized)
    (asserts! (is-valid-hash project-hash) err-invalid-hash)
    (asserts! (is-valid-title title) err-invalid-title)
    (asserts! (is-valid-description description) err-invalid-description)
    (asserts! (is-none (map-get? hash-to-project { project-hash: project-hash })) err-already-registered)
    
    ;; Store project details
    (map-set projects
      { project-id: project-id }
      {
        project-hash: project-hash,
        owner: caller,
        title: title,
        description: description,
        registration-height: current-height,
        registration-timestamp: timestamp,
        metadata-uri: metadata-uri,
        is-active: true
      }
    )
    
    ;; Map hash to project ID
    (map-set hash-to-project
      { project-hash: project-hash }
      { project-id: project-id }
    )
    
    ;; Track owner's project
    (let
      ((owner-index (increment-owner-count caller)))
      (map-set owner-projects
        { owner: caller, index: (- owner-index u1) }
        { project-id: project-id }
      )
    )
    
    ;; Increment total projects
    (var-set total-projects project-id)
    
    (ok project-id)
  )
)

;; Add a contributor to a project
(define-public (add-contributor
  (project-id uint)
  (contributor principal)
  (role (string-ascii 50))
)
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (caller tx-sender)
    )
    ;; Only project owner can add contributors
    (asserts! (is-eq caller (get owner project)) err-unauthorized)
    (asserts! (get is-active project) err-not-found)
    
    ;; Add contributor
    (map-set project-contributors
      { project-id: project-id, contributor: contributor }
      { added-at: stacks-block-height, role: role }
    )
    
    (ok true)
  )
)

;; Deactivate a project (soft delete)
(define-public (deactivate-project (project-id uint))
  (let
    (
      (project (unwrap! (map-get? projects { project-id: project-id }) err-not-found))
      (caller tx-sender)
    )
    ;; Only owner can deactivate
    (asserts! (is-eq caller (get owner project)) err-unauthorized)
    
    ;; Update project status
    (map-set projects
      { project-id: project-id }
      (merge project { is-active: false })
    )
    
    (ok true)
  )
)

;; Read-only Functions

;; Get project details by ID
(define-read-only (get-project-info (project-id uint))
  (ok (map-get? projects { project-id: project-id }))
)

;; Get project ID by hash
(define-read-only (get-project-by-hash (project-hash (buff 32)))
  (ok (map-get? hash-to-project { project-hash: project-hash }))
)

;; Verify if a principal is the owner of a project
(define-read-only (verify-owner (project-id uint) (address principal))
  (let
    ((project (map-get? projects { project-id: project-id })))
    (match project
      proj (ok (is-eq (get owner proj) address))
      (ok false)
    )
  )
)

;; Get registration timestamp
(define-read-only (get-registration-timestamp (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (get registration-height project))
    err-not-found
  )
)

;; Get total number of registered projects
(define-read-only (get-total-projects)
  (ok (var-get total-projects))
)

;; Get number of projects by owner
(define-read-only (get-owner-project-count (owner principal))
  (ok (default-to u0 (get count (map-get? owner-project-count { owner: owner }))))
)

;; Get project ID at owner's index
(define-read-only (get-owner-project-at-index (owner principal) (index uint))
  (ok (map-get? owner-projects { owner: owner, index: index }))
)

;; Check if contributor exists for project
(define-read-only (get-contributor-info (project-id uint) (contributor principal))
  (ok (map-get? project-contributors { project-id: project-id, contributor: contributor }))
)

;; Check if registry is active
(define-read-only (is-registry-active)
  (ok (var-get registry-active))
)

;; Get project hash for verification
(define-read-only (get-project-hash (project-id uint))
  (match (map-get? projects { project-id: project-id })
    project (ok (some (get project-hash project)))
    (ok none)
  )
)

;; title: ip-registry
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

