;; Certification Platform for Organic Transition
;; Manages soil preparation tracking, practice implementation, documentation, and certification coordination

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-phase (err u103))

;; Data Variables
(define-data-var farm-counter uint u0)
(define-data-var practice-counter uint u0)

;; Data Maps
(define-map farms
  { farm-id: uint }
  {
    owner: principal,
    farm-name: (string-ascii 100),
    acreage: uint,
    transition-phase: (string-ascii 20),
    start-date: uint,
    certification-target: uint
  }
)

(define-map soil-assessments
  { farm-id: uint }
  {
    ph-level: uint,
    organic-matter: uint,
    assessment-date: uint,
    assessor: principal,
    notes: (string-ascii 300)
  }
)

(define-map practices
  { practice-id: uint }
  {
    farm-id: uint,
    practice-type: (string-ascii 50),
    implementation-date: uint,
    description: (string-ascii 200),
    verified: bool,
    verifier: (optional principal)
  }
)

(define-map documentation
  { farm-id: uint, doc-type: (string-ascii 50) }
  {
    document-hash: (string-ascii 64),
    upload-date: uint,
    uploader: principal,
    status: (string-ascii 20)
  }
)

(define-map certification-status
  { farm-id: uint }
  {
    application-submitted: bool,
    submission-date: uint,
    certification-body: (string-ascii 100),
    status: (string-ascii 20),
    certification-date: (optional uint)
  }
)

;; Public Functions

(define-public (register-farm (farm-name (string-ascii 100)) (acreage uint) (certification-target uint))
  (let
    (
      (farm-id (+ (var-get farm-counter) u1))
    )
    (map-set farms
      { farm-id: farm-id }
      {
        owner: tx-sender,
        farm-name: farm-name,
        acreage: acreage,
        transition-phase: "preparation",
        start-date: stacks-block-height,
        certification-target: certification-target
      }
    )
    (var-set farm-counter farm-id)
    (ok farm-id)
  )
)

(define-public (record-soil-assessment (farm-id uint) (ph-level uint) (organic-matter uint) (notes (string-ascii 300)))
  (let
    (
      (farm (map-get? farms { farm-id: farm-id }))
    )
    (asserts! (is-some farm) err-not-found)
    (asserts! (is-eq (get owner (unwrap-panic farm)) tx-sender) err-unauthorized)
    (map-set soil-assessments
      { farm-id: farm-id }
      {
        ph-level: ph-level,
        organic-matter: organic-matter,
        assessment-date: stacks-block-height,
        assessor: tx-sender,
        notes: notes
      }
    )
    (ok true)
  )
)

(define-public (add-practice (farm-id uint) (practice-type (string-ascii 50)) (description (string-ascii 200)))
  (let
    (
      (practice-id (+ (var-get practice-counter) u1))
      (farm (map-get? farms { farm-id: farm-id }))
    )
    (asserts! (is-some farm) err-not-found)
    (asserts! (is-eq (get owner (unwrap-panic farm)) tx-sender) err-unauthorized)
    (map-set practices
      { practice-id: practice-id }
      {
        farm-id: farm-id,
        practice-type: practice-type,
        implementation-date: stacks-block-height,
        description: description,
        verified: false,
        verifier: none
      }
    )
    (var-set practice-counter practice-id)
    (ok practice-id)
  )
)

(define-public (verify-practice (practice-id uint))
  (let
    (
      (practice (map-get? practices { practice-id: practice-id }))
    )
    (asserts! (is-some practice) err-not-found)
    (map-set practices
      { practice-id: practice-id }
      (merge (unwrap-panic practice) 
        { 
          verified: true,
          verifier: (some tx-sender)
        }
      )
    )
    (ok true)
  )
)

(define-public (submit-documentation (farm-id uint) (doc-type (string-ascii 50)) (document-hash (string-ascii 64)))
  (let
    (
      (farm (map-get? farms { farm-id: farm-id }))
    )
    (asserts! (is-some farm) err-not-found)
    (asserts! (is-eq (get owner (unwrap-panic farm)) tx-sender) err-unauthorized)
    (map-set documentation
      { farm-id: farm-id, doc-type: doc-type }
      {
        document-hash: document-hash,
        upload-date: stacks-block-height,
        uploader: tx-sender,
        status: "pending"
      }
    )
    (ok true)
  )
)

(define-public (submit-certification-application (farm-id uint) (certification-body (string-ascii 100)))
  (let
    (
      (farm (map-get? farms { farm-id: farm-id }))
    )
    (asserts! (is-some farm) err-not-found)
    (asserts! (is-eq (get owner (unwrap-panic farm)) tx-sender) err-unauthorized)
    (map-set certification-status
      { farm-id: farm-id }
      {
        application-submitted: true,
        submission-date: stacks-block-height,
        certification-body: certification-body,
        status: "under-review",
        certification-date: none
      }
    )
    (map-set farms
      { farm-id: farm-id }
      (merge (unwrap-panic farm) { transition-phase: "certification" })
    )
    (ok true)
  )
)

(define-public (update-transition-phase (farm-id uint) (new-phase (string-ascii 20)))
  (let
    (
      (farm (map-get? farms { farm-id: farm-id }))
    )
    (asserts! (is-some farm) err-not-found)
    (asserts! (is-eq (get owner (unwrap-panic farm)) tx-sender) err-unauthorized)
    (map-set farms
      { farm-id: farm-id }
      (merge (unwrap-panic farm) { transition-phase: new-phase })
    )
    (ok true)
  )
)

;; Read-Only Functions

(define-read-only (get-farm (farm-id uint))
  (ok (map-get? farms { farm-id: farm-id }))
)

(define-read-only (get-soil-assessment (farm-id uint))
  (ok (map-get? soil-assessments { farm-id: farm-id }))
)

(define-read-only (get-practice (practice-id uint))
  (ok (map-get? practices { practice-id: practice-id }))
)

(define-read-only (get-documentation (farm-id uint) (doc-type (string-ascii 50)))
  (ok (map-get? documentation { farm-id: farm-id, doc-type: doc-type }))
)

(define-read-only (get-certification-status (farm-id uint))
  (ok (map-get? certification-status { farm-id: farm-id }))
)

(define-read-only (get-farm-count)
  (ok (var-get farm-counter))
)

(define-read-only (get-practice-count)
  (ok (var-get practice-counter))
)
