;; Source Verification Smart Contract
;; Verify credibility of news sources and journalist credentials

;; Error constants
(define-constant ERR-NOT-AUTHORIZED (err u1000))
(define-constant ERR-SOURCE-NOT-FOUND (err u1001))
(define-constant ERR-INVALID-DATA (err u1002))
(define-constant ERR-ALREADY-VERIFIED (err u1003))
(define-constant ERR-INSUFFICIENT-REVIEWS (err u1004))

;; Data variables
(define-data-var contract-owner principal tx-sender)
(define-data-var journalist-id-counter uint u0)
(define-data-var outlet-id-counter uint u0)
(define-data-var review-id-counter uint u0)

;; Verification thresholds
(define-constant MIN-REVIEWS-REQUIRED u3)
(define-constant VERIFICATION-THRESHOLD u70) ;; 70% approval needed

;; Data maps
(define-map journalists
  { journalist-id: uint }
  {
    address: principal,
    name: (string-ascii 100),
    email: (string-ascii 100),
    bio: (string-ascii 500),
    experience-years: uint,
    specialization: (string-ascii 100),
    portfolio-links: (string-ascii 300),
    verified: bool,
    credibility-score: uint,
    total-reviews: uint,
    registered-at: uint
  }
)

(define-map news-outlets
  { outlet-id: uint }
  {
    name: (string-ascii 100),
    website: (string-ascii 200),
    description: (string-ascii 500),
    editorial-policy: (string-ascii 1000),
    founded-year: uint,
    location: (string-ascii 100),
    owner: principal,
    verified: bool,
    credibility-score: uint,
    staff-count: uint,
    registered-at: uint
  }
)

(define-map credibility-reviews
  { review-id: uint }
  {
    target-type: (string-ascii 20), ;; "journalist" or "outlet"
    target-id: uint,
    reviewer: principal,
    credibility-rating: uint,
    evidence: (string-ascii 500),
    comments: (string-ascii 300),
    review-date: uint,
    verified-reviewer: bool
  }
)

(define-map verification-applications
  { application-id: uint }
  {
    applicant: principal,
    application-type: (string-ascii 20),
    target-id: uint,
    supporting-documents: (string-ascii 500),
    status: (string-ascii 20),
    submitted-at: uint,
    processed-at: (optional uint)
  }
)

(define-map reviewer-qualifications
  { reviewer: principal }
  {
    qualified: bool,
    expertise-areas: (string-ascii 200),
    review-count: uint,
    accuracy-score: uint,
    certified-at: uint
  }
)

;; Private functions
(define-private (is-contract-owner)
  (is-eq tx-sender (var-get contract-owner))
)

(define-private (is-qualified-reviewer)
  (match (map-get? reviewer-qualifications { reviewer: tx-sender })
    qualification (get qualified qualification)
    false
  )
)

(define-private (calculate-credibility-score (target-type (string-ascii 20)) (target-id uint))
  ;; Simplified calculation - in real implementation would aggregate reviews
  u75
)

(define-private (get-reviews-for-target (target-type (string-ascii 20)) (target-id uint))
  ;; Simplified: In real implementation, this would filter all reviews
  (list)
)

;; Public functions

;; Register as a journalist
(define-public (register-journalist
    (name (string-ascii 100))
    (email (string-ascii 100))
    (bio (string-ascii 500))
    (experience-years uint)
    (specialization (string-ascii 100))
    (portfolio-links (string-ascii 300))
  )
  (let (
    (new-journalist-id (+ (var-get journalist-id-counter) u1))
  )
    (asserts! (> (len name) u0) ERR-INVALID-DATA)
    (asserts! (> (len email) u0) ERR-INVALID-DATA)
    
    (map-set journalists
      { journalist-id: new-journalist-id }
      {
        address: tx-sender,
        name: name,
        email: email,
        bio: bio,
        experience-years: experience-years,
        specialization: specialization,
        portfolio-links: portfolio-links,
        verified: false,
        credibility-score: u50, ;; Starting score
        total-reviews: u0,
        registered-at: burn-block-height
      }
    )
    
    (var-set journalist-id-counter new-journalist-id)
    (ok new-journalist-id)
  )
)

;; Register news outlet
(define-public (register-outlet
    (name (string-ascii 100))
    (website (string-ascii 200))
    (description (string-ascii 500))
    (editorial-policy (string-ascii 1000))
    (founded-year uint)
    (location (string-ascii 100))
    (staff-count uint)
  )
  (let (
    (new-outlet-id (+ (var-get outlet-id-counter) u1))
  )
    (asserts! (> (len name) u0) ERR-INVALID-DATA)
    (asserts! (> (len website) u0) ERR-INVALID-DATA)
    (asserts! (> staff-count u0) ERR-INVALID-DATA)
    
    (map-set news-outlets
      { outlet-id: new-outlet-id }
      {
        name: name,
        website: website,
        description: description,
        editorial-policy: editorial-policy,
        founded-year: founded-year,
        location: location,
        owner: tx-sender,
        verified: false,
        credibility-score: u50,
        staff-count: staff-count,
        registered-at: burn-block-height
      }
    )
    
    (var-set outlet-id-counter new-outlet-id)
    (ok new-outlet-id)
  )
)

;; Submit credibility review
(define-public (submit-credibility-review
    (target-type (string-ascii 20))
    (target-id uint)
    (credibility-rating uint)
    (evidence (string-ascii 500))
    (comments (string-ascii 300))
  )
  (let (
    (new-review-id (+ (var-get review-id-counter) u1))
    (is-verified-reviewer (is-qualified-reviewer))
  )
    (asserts! (or (is-eq target-type "journalist") (is-eq target-type "outlet")) ERR-INVALID-DATA)
    (asserts! (<= credibility-rating u100) ERR-INVALID-DATA)
    (asserts! (> (len evidence) u0) ERR-INVALID-DATA)
    
    (map-set credibility-reviews
      { review-id: new-review-id }
      {
        target-type: target-type,
        target-id: target-id,
        reviewer: tx-sender,
        credibility-rating: credibility-rating,
        evidence: evidence,
        comments: comments,
        review-date: burn-block-height,
        verified-reviewer: is-verified-reviewer
      }
    )
    
    ;; Update reviewer stats if qualified
    (if is-verified-reviewer
      (match (map-get? reviewer-qualifications { reviewer: tx-sender })
        qualification
        (map-set reviewer-qualifications
          { reviewer: tx-sender }
          (merge qualification {
            review-count: (+ (get review-count qualification) u1)
          })
        )
        false
      )
      true
    )
    
    (var-set review-id-counter new-review-id)
    (ok new-review-id)
  )
)

;; Certify reviewer
(define-public (certify-reviewer
    (reviewer principal)
    (expertise-areas (string-ascii 200))
  )
  (begin
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    
    (map-set reviewer-qualifications
      { reviewer: reviewer }
      {
        qualified: true,
        expertise-areas: expertise-areas,
        review-count: u0,
        accuracy-score: u100, ;; Starting with perfect score
        certified-at: burn-block-height
      }
    )
    (ok true)
  )
)

;; Process verification based on reviews
(define-public (process-verification (target-type (string-ascii 20)) (target-id uint))
  (let (
    (review-summary (calculate-verification-eligibility target-type target-id))
  )
    (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
    (asserts! (or (is-eq target-type "journalist") (is-eq target-type "outlet")) ERR-INVALID-DATA)
    
    (if (is-eq target-type "journalist")
      (match (map-get? journalists { journalist-id: target-id })
        journalist
        (let (
          (new-score (get credibility-score review-summary))
          (should-verify (>= new-score VERIFICATION-THRESHOLD))
        )
          (map-set journalists
            { journalist-id: target-id }
            (merge journalist {
              verified: should-verify,
              credibility-score: new-score,
              total-reviews: (get review-count review-summary)
            })
          )
          (ok should-verify)
        )
        ERR-SOURCE-NOT-FOUND
      )
      (match (map-get? news-outlets { outlet-id: target-id })
        outlet
        (let (
          (new-score (get credibility-score review-summary))
          (should-verify (>= new-score VERIFICATION-THRESHOLD))
        )
          (map-set news-outlets
            { outlet-id: target-id }
            (merge outlet {
              verified: should-verify,
              credibility-score: new-score
            })
          )
          (ok should-verify)
        )
        ERR-SOURCE-NOT-FOUND
      )
    )
  )
)

;; Calculate verification eligibility
(define-private (calculate-verification-eligibility (target-type (string-ascii 20)) (target-id uint))
  ;; Simplified calculation - in real implementation would aggregate all reviews
  { credibility-score: u75, review-count: u5 }
)

;; Update journalist profile
(define-public (update-journalist-profile
    (journalist-id uint)
    (bio (string-ascii 500))
    (specialization (string-ascii 100))
    (portfolio-links (string-ascii 300))
  )
  (match (map-get? journalists { journalist-id: journalist-id })
    journalist
    (begin
      (asserts! (is-eq tx-sender (get address journalist)) ERR-NOT-AUTHORIZED)
      
      (map-set journalists
        { journalist-id: journalist-id }
        (merge journalist {
          bio: bio,
          specialization: specialization,
          portfolio-links: portfolio-links
        })
      )
      (ok true)
    )
    ERR-SOURCE-NOT-FOUND
  )
)

;; Read-only functions

;; Get journalist details
(define-read-only (get-journalist (journalist-id uint))
  (map-get? journalists { journalist-id: journalist-id })
)

;; Get news outlet details
(define-read-only (get-outlet (outlet-id uint))
  (map-get? news-outlets { outlet-id: outlet-id })
)

;; Get credibility review
(define-read-only (get-review (review-id uint))
  (map-get? credibility-reviews { review-id: review-id })
)

;; Check if source is verified
(define-read-only (is-source-verified (source-type (string-ascii 20)) (source-id uint))
  (if (is-eq source-type "journalist")
    (match (map-get? journalists { journalist-id: source-id })
      journalist (get verified journalist)
      false
    )
    (if (is-eq source-type "outlet")
      (match (map-get? news-outlets { outlet-id: source-id })
        outlet (get verified outlet)
        false
      )
      false
    )
  )
)

;; Get reviewer qualification
(define-read-only (get-reviewer-qualification (reviewer principal))
  (map-get? reviewer-qualifications { reviewer: reviewer })
)

;; Get counters
(define-read-only (get-counters)
  {
    journalists: (var-get journalist-id-counter),
    outlets: (var-get outlet-id-counter),
    reviews: (var-get review-id-counter)
  }
)
