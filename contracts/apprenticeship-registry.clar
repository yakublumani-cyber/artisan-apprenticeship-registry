;; Artisan Apprenticeship Registry Smart Contract
;; Records and certifies completion of artisan apprenticeships on-chain

;; Constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-status (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-invalid-parameters (err u105))
(define-constant err-not-master (err u106))
(define-constant err-already-certified (err u107))
(define-constant err-insufficient-milestones (err u108))
(define-constant err-apprenticeship-not-active (err u109))
(define-constant err-master-inactive (err u110))

;; Apprenticeship status constants
(define-constant status-active u1)
(define-constant status-paused u2)
(define-constant status-completed u3)
(define-constant status-terminated u4)

;; Data Variables
(define-data-var apprenticeship-nonce uint u0)
(define-data-var milestone-nonce uint u0)
(define-data-var certification-nonce uint u0)
(define-data-var assessment-nonce uint u0)

;; Master Artisan Registry
(define-map masters
  principal
  {
    craft-specialization: (string-ascii 100),
    registration-date: uint,
    active: bool,
    total-apprentices: uint,
    completed-apprenticeships: uint,
    reputation-score: uint
  }
)

;; Apprenticeship Records
(define-map apprenticeships
  uint
  {
    apprentice: principal,
    master: principal,
    craft: (string-ascii 100),
    start-block: uint,
    duration-blocks: uint,
    required-milestones: uint,
    completed-milestones: uint,
    status: uint,
    program-description: (string-ascii 500),
    completion-block: (optional uint)
  }
)

;; Milestone Records
(define-map milestones
  uint
  {
    apprenticeship-id: uint,
    milestone-number: uint,
    description: (string-ascii 200),
    completion-block: uint,
    verified-by: principal,
    skill-category: (string-ascii 50),
    notes: (string-ascii 300)
  }
)

;; Assessment Records
(define-map assessments
  uint
  {
    apprenticeship-id: uint,
    assessment-type: (string-ascii 50),
    score: uint,
    max-score: uint,
    evaluation-date: uint,
    evaluator: principal,
    feedback: (string-ascii 500),
    competencies: (list 10 (string-ascii 50))
  }
)

;; Certification Records
(define-map certifications
  uint
  {
    apprenticeship-id: uint,
    apprentice: principal,
    master: principal,
    craft: (string-ascii 100),
    issue-date: uint,
    final-score: uint,
    certification-level: (string-ascii 50),
    skills-acquired: (list 15 (string-ascii 50)),
    verification-hash: (buff 32)
  }
)

;; Apprentice Lookup Maps
(define-map apprentice-to-apprenticeships
  { apprentice: principal, index: uint }
  uint
)

(define-map apprentice-apprenticeship-count
  principal
  uint
)

;; Master Lookup Maps
(define-map master-to-apprenticeships
  { master: principal, index: uint }
  uint
)

(define-map master-apprenticeship-count
  principal
  uint
)

;; Certification Lookup
(define-map apprenticeship-certification
  uint
  uint
)

;; Administrative Functions

(define-public (register-master (master principal) (craft (string-ascii 100)))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (asserts! (is-none (map-get? masters master)) err-already-exists)
    (asserts! (> (len craft) u0) err-invalid-parameters)
    (ok (map-set masters master {
      craft-specialization: craft,
      registration-date: stacks-block-height,
      active: true,
      total-apprentices: u0,
      completed-apprenticeships: u0,
      reputation-score: u100
    }))
  )
)

(define-public (update-master-status (master principal) (active bool))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let ((master-data (unwrap! (map-get? masters master) err-not-found)))
      (ok (map-set masters master (merge master-data { active: active })))
    )
  )
)

(define-public (update-master-reputation (master principal) (new-score uint))
  (begin
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (let ((master-data (unwrap! (map-get? masters master) err-not-found)))
      (ok (map-set masters master (merge master-data { reputation-score: new-score })))
    )
  )
)

;; Apprenticeship Management Functions

(define-public (create-apprenticeship 
  (apprentice principal)
  (craft (string-ascii 100))
  (duration-blocks uint)
  (required-milestones uint)
  (program-description (string-ascii 500))
)
  (let
    (
      (master-data (unwrap! (map-get? masters tx-sender) err-not-master))
      (apprenticeship-id (var-get apprenticeship-nonce))
      (apprentice-count (default-to u0 (map-get? apprentice-apprenticeship-count apprentice)))
      (master-count (default-to u0 (map-get? master-apprenticeship-count tx-sender)))
    )
    (asserts! (get active master-data) err-master-inactive)
    (asserts! (> duration-blocks u0) err-invalid-parameters)
    (asserts! (> required-milestones u0) err-invalid-parameters)
    (asserts! (> (len craft) u0) err-invalid-parameters)
    
    (map-set apprenticeships apprenticeship-id {
      apprentice: apprentice,
      master: tx-sender,
      craft: craft,
      start-block: stacks-block-height,
      duration-blocks: duration-blocks,
      required-milestones: required-milestones,
      completed-milestones: u0,
      status: status-active,
      program-description: program-description,
      completion-block: none
    })
    
    (map-set apprentice-to-apprenticeships
      { apprentice: apprentice, index: apprentice-count }
      apprenticeship-id
    )
    (map-set apprentice-apprenticeship-count apprentice (+ apprentice-count u1))
    
    (map-set master-to-apprenticeships
      { master: tx-sender, index: master-count }
      apprenticeship-id
    )
    (map-set master-apprenticeship-count tx-sender (+ master-count u1))
    
    (map-set masters tx-sender (merge master-data {
      total-apprentices: (+ (get total-apprentices master-data) u1)
    }))
    
    (var-set apprenticeship-nonce (+ apprenticeship-id u1))
    (ok apprenticeship-id)
  )
)

(define-public (record-milestone
  (apprenticeship-id uint)
  (description (string-ascii 200))
  (skill-category (string-ascii 50))
  (notes (string-ascii 300))
)
  (let
    (
      (apprenticeship (unwrap! (map-get? apprenticeships apprenticeship-id) err-not-found))
      (milestone-id (var-get milestone-nonce))
    )
    (asserts! (is-eq tx-sender (get master apprenticeship)) err-unauthorized)
    (asserts! (is-eq (get status apprenticeship) status-active) err-apprenticeship-not-active)
    (asserts! (> (len description) u0) err-invalid-parameters)
    
    (let ((new-milestone-count (+ (get completed-milestones apprenticeship) u1)))
      (map-set milestones milestone-id {
        apprenticeship-id: apprenticeship-id,
        milestone-number: new-milestone-count,
        description: description,
        completion-block: stacks-block-height,
        verified-by: tx-sender,
        skill-category: skill-category,
        notes: notes
      })
      
      (map-set apprenticeships apprenticeship-id (merge apprenticeship {
        completed-milestones: new-milestone-count
      }))
      
      (var-set milestone-nonce (+ milestone-id u1))
      (ok milestone-id)
    )
  )
)

(define-public (submit-assessment
  (apprenticeship-id uint)
  (assessment-type (string-ascii 50))
  (score uint)
  (max-score uint)
  (feedback (string-ascii 500))
  (competencies (list 10 (string-ascii 50)))
)
  (let
    (
      (apprenticeship (unwrap! (map-get? apprenticeships apprenticeship-id) err-not-found))
      (assessment-id (var-get assessment-nonce))
    )
    (asserts! (is-eq tx-sender (get master apprenticeship)) err-unauthorized)
    (asserts! (<= score max-score) err-invalid-parameters)
    (asserts! (> max-score u0) err-invalid-parameters)
    
    (map-set assessments assessment-id {
      apprenticeship-id: apprenticeship-id,
      assessment-type: assessment-type,
      score: score,
      max-score: max-score,
      evaluation-date: stacks-block-height,
      evaluator: tx-sender,
      feedback: feedback,
      competencies: competencies
    })
    
    (var-set assessment-nonce (+ assessment-id u1))
    (ok assessment-id)
  )
)

(define-public (update-apprenticeship-status (apprenticeship-id uint) (new-status uint))
  (let
    (
      (apprenticeship (unwrap! (map-get? apprenticeships apprenticeship-id) err-not-found))
    )
    (asserts! (is-eq tx-sender (get master apprenticeship)) err-unauthorized)
    (asserts! (or (is-eq new-status status-active)
                  (or (is-eq new-status status-paused)
                      (or (is-eq new-status status-completed)
                          (is-eq new-status status-terminated))))
              err-invalid-status)
    
    (let ((updated-apprenticeship 
      (if (is-eq new-status status-completed)
        (merge apprenticeship {
          status: new-status,
          completion-block: (some stacks-block-height)
        })
        (merge apprenticeship { status: new-status })
      )
    ))
      (map-set apprenticeships apprenticeship-id updated-apprenticeship)
      
      (if (is-eq new-status status-completed)
        (let ((master-data (unwrap! (map-get? masters (get master apprenticeship)) err-not-found)))
          (map-set masters (get master apprenticeship) (merge master-data {
            completed-apprenticeships: (+ (get completed-apprenticeships master-data) u1)
          }))
          (ok true)
        )
        (ok true)
      )
    )
  )
)

(define-public (issue-certification
  (apprenticeship-id uint)
  (final-score uint)
  (certification-level (string-ascii 50))
  (skills-acquired (list 15 (string-ascii 50)))
  (verification-hash (buff 32))
)
  (let
    (
      (apprenticeship (unwrap! (map-get? apprenticeships apprenticeship-id) err-not-found))
      (certification-id (var-get certification-nonce))
    )
    (asserts! (is-eq tx-sender (get master apprenticeship)) err-unauthorized)
    (asserts! (is-eq (get status apprenticeship) status-completed) err-apprenticeship-not-active)
    (asserts! (>= (get completed-milestones apprenticeship) (get required-milestones apprenticeship)) 
              err-insufficient-milestones)
    (asserts! (is-none (map-get? apprenticeship-certification apprenticeship-id)) err-already-certified)
    (asserts! (> (len certification-level) u0) err-invalid-parameters)
    
    (map-set certifications certification-id {
      apprenticeship-id: apprenticeship-id,
      apprentice: (get apprentice apprenticeship),
      master: (get master apprenticeship),
      craft: (get craft apprenticeship),
      issue-date: stacks-block-height,
      final-score: final-score,
      certification-level: certification-level,
      skills-acquired: skills-acquired,
      verification-hash: verification-hash
    })
    
    (map-set apprenticeship-certification apprenticeship-id certification-id)
    (var-set certification-nonce (+ certification-id u1))
    (ok certification-id)
  )
)

;; Read-Only Functions

(define-read-only (get-apprenticeship (apprenticeship-id uint))
  (ok (map-get? apprenticeships apprenticeship-id))
)

(define-read-only (get-milestone (milestone-id uint))
  (ok (map-get? milestones milestone-id))
)

(define-read-only (get-assessment (assessment-id uint))
  (ok (map-get? assessments assessment-id))
)

(define-read-only (get-certification (certification-id uint))
  (ok (map-get? certifications certification-id))
)

(define-read-only (get-certification-by-apprenticeship (apprenticeship-id uint))
  (match (map-get? apprenticeship-certification apprenticeship-id)
    cert-id (ok (map-get? certifications cert-id))
    (ok none)
  )
)

(define-read-only (get-master-info (master principal))
  (ok (map-get? masters master))
)

(define-read-only (is-master (address principal))
  (match (map-get? masters address)
    master-data (ok (get active master-data))
    (ok false)
  )
)

(define-read-only (get-apprentice-apprenticeship-count (apprentice principal))
  (ok (default-to u0 (map-get? apprentice-apprenticeship-count apprentice)))
)

(define-read-only (get-master-apprenticeship-count (master principal))
  (ok (default-to u0 (map-get? master-apprenticeship-count master)))
)

(define-read-only (get-apprentice-apprenticeship-by-index (apprentice principal) (index uint))
  (match (map-get? apprentice-to-apprenticeships { apprentice: apprentice, index: index })
    apprenticeship-id (ok (map-get? apprenticeships apprenticeship-id))
    (ok none)
  )
)

(define-read-only (get-master-apprenticeship-by-index (master principal) (index uint))
  (match (map-get? master-to-apprenticeships { master: master, index: index })
    apprenticeship-id (ok (map-get? apprenticeships apprenticeship-id))
    (ok none)
  )
)

(define-read-only (get-contract-owner)
  (ok contract-owner)
)

(define-read-only (get-total-apprenticeships)
  (ok (var-get apprenticeship-nonce))
)

(define-read-only (get-total-milestones)
  (ok (var-get milestone-nonce))
)

(define-read-only (get-total-certifications)
  (ok (var-get certification-nonce))
)

(define-read-only (get-total-assessments)
  (ok (var-get assessment-nonce))
)

(define-read-only (verify-certification (certification-id uint) (verification-hash (buff 32)))
  (match (map-get? certifications certification-id)
    cert (ok (is-eq (get verification-hash cert) verification-hash))
    (ok false)
  )
)

;; title: apprenticeship-registry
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

