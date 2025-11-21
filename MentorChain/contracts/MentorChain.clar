;; MentorChain - Decentralized Skill-Based Mentorship Marketplace
;; A platform connecting mentors and mentees through structured learning sessions
;; with reputation tracking, session verification, and token rewards

;; Contract constants
(define-constant contract-owner tx-sender)
(define-constant err-owner-only (err u100))
(define-constant err-not-found (err u101))
(define-constant err-unauthorized (err u102))
(define-constant err-invalid-input (err u103))
(define-constant err-already-exists (err u104))
(define-constant err-session-not-completed (err u105))
(define-constant err-already-rated (err u106))
(define-constant err-insufficient-balance (err u107))
(define-constant err-self-mentorship (err u108))

;; Token constants
(define-constant token-name "MentorChain Token")
(define-constant token-symbol "MNTR")
(define-constant token-decimals u6)
(define-constant reward-mentor-registration u100000000)
(define-constant reward-session-completion u50000000)
(define-constant reward-high-rating u75000000)
(define-constant session-booking-fee u10000000)

;; Data variables
(define-data-var total-token-supply uint u0)
(define-data-var next-mentor-id uint u1)
(define-data-var next-session-id uint u1)
(define-data-var total-sessions-completed uint u0)

;; Token balances
(define-map token-balances principal uint)

;; Mentor profiles
(define-map mentors
  uint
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
)

;; Mentor lookup by address
(define-map mentor-addresses principal uint)

;; Mentee profiles
(define-map mentee-profiles
  principal
  {
    total-sessions-attended: uint,
    total-spent: uint,
    skills-learning: (list 5 (string-ascii 64)),
    reputation-score: uint,
    join-date: uint,
    last-activity: uint
  }
)

;; Learning sessions
(define-map learning-sessions
  uint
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
)

;; Session ratings
(define-map session-ratings
  uint
  {
    quality-score: uint,
    communication-score: uint,
    knowledge-score: uint,
    mentee-feedback: (string-ascii 256),
    mentor-feedback: (string-ascii 256)
  }
)

;; Helper function to get or create mentee profile
(define-private (get-or-create-mentee-profile (mentee principal))
  (match (map-get? mentee-profiles mentee)
    profile profile
    {
      total-sessions-attended: u0,
      total-spent: u0,
      skills-learning: (list),
      reputation-score: u100,
      join-date: block-height,
      last-activity: block-height
    }
  )
)

;; Token functions
(define-read-only (get-name)
  (ok token-name)
)

(define-read-only (get-symbol)
  (ok token-symbol)
)

(define-read-only (get-decimals)
  (ok token-decimals)
)

(define-read-only (get-balance (account principal))
  (ok (default-to u0 (map-get? token-balances account)))
)

(define-read-only (get-total-supply)
  (ok (var-get total-token-supply))
)

(define-private (mint-tokens (recipient principal) (amount uint))
  (let (
    (current-balance (default-to u0 (map-get? token-balances recipient)))
    (new-balance (+ current-balance amount))
    (new-supply (+ (var-get total-token-supply) amount))
  )
    (map-set token-balances recipient new-balance)
    (var-set total-token-supply new-supply)
    (ok amount)
  )
)

(define-private (burn-tokens (account principal) (amount uint))
  (let (
    (current-balance (default-to u0 (map-get? token-balances account)))
  )
    (asserts! (>= current-balance amount) err-insufficient-balance)
    (map-set token-balances account (- current-balance amount))
    (var-set total-token-supply (- (var-get total-token-supply) amount))
    (ok amount)
  )
)

;; Register as a mentor
(define-public (register-mentor (skill-category (string-ascii 64)) (expertise-description (string-ascii 256)) (hourly-rate uint))
  (let (
    (mentor-id (var-get next-mentor-id))
  )
    (asserts! (is-none (map-get? mentor-addresses tx-sender)) err-already-exists)
    (asserts! (> (len skill-category) u0) err-invalid-input)
    (asserts! (> (len expertise-description) u0) err-invalid-input)
    (asserts! (> hourly-rate u0) err-invalid-input)
    
    (map-set mentors mentor-id {
      mentor-address: tx-sender,
      skill-category: skill-category,
      expertise-description: expertise-description,
      hourly-rate: hourly-rate,
      total-sessions: u0,
      average-rating: u0,
      total-ratings: u0,
      verified: false,
      active: true,
      joined-at: block-height
    })
    
    (map-set mentor-addresses tx-sender mentor-id)
    (var-set next-mentor-id (+ mentor-id u1))

    ;; Award registration reward
    (unwrap-panic (mint-tokens tx-sender reward-mentor-registration))

    (print {action: "mentor-registered", mentor-id: mentor-id, mentor: tx-sender, skill: skill-category})
    (ok mentor-id)
  )
)

;; Book a learning session
(define-public (book-session (mentor-id uint) (skill-focus (string-ascii 128)) (duration-hours uint))
  (let (
    (session-id (var-get next-session-id))
    (mentor (unwrap! (map-get? mentors mentor-id) err-not-found))
    (mentee-profile (get-or-create-mentee-profile tx-sender))
    (session-fee (* (get hourly-rate mentor) duration-hours))
  )
    (asserts! (not (is-eq tx-sender (get mentor-address mentor))) err-self-mentorship)
    (asserts! (get active mentor) err-unauthorized)
    (asserts! (> duration-hours u0) err-invalid-input)
    (asserts! (<= duration-hours u8) err-invalid-input)
    
    ;; Burn booking fee from mentee
    (try! (burn-tokens tx-sender session-booking-fee))
    
    (map-set learning-sessions session-id {
      mentor-id: mentor-id,
      mentee: tx-sender,
      skill-focus: skill-focus,
      scheduled-at: block-height,
      duration-hours: duration-hours,
      session-fee: session-fee,
      completed: false,
      mentee-rated: false,
      mentor-rated: false,
      created-at: block-height
    })
    
    ;; Update mentee profile
    (map-set mentee-profiles tx-sender
      (merge mentee-profile {
        total-spent: (+ (get total-spent mentee-profile) session-fee),
        last-activity: block-height
      })
    )
    
    (var-set next-session-id (+ session-id u1))
    (print {action: "session-booked", session-id: session-id, mentor-id: mentor-id, mentee: tx-sender})
    (ok session-id)
  )
)

;; Mark session as completed by mentor
(define-public (complete-session (session-id uint))
  (let (
    (session (unwrap! (map-get? learning-sessions session-id) err-not-found))
    (mentor-id (get mentor-id session))
    (mentor (unwrap! (map-get? mentors mentor-id) err-not-found))
    (mentee-profile (get-or-create-mentee-profile (get mentee session)))
  )
    (asserts! (is-eq tx-sender (get mentor-address mentor)) err-unauthorized)
    (asserts! (not (get completed session)) err-already-exists)
    
    (map-set learning-sessions session-id (merge session {completed: true}))
    
    ;; Update mentor stats
    (map-set mentors mentor-id
      (merge mentor {
        total-sessions: (+ (get total-sessions mentor) u1)
      })
    )
    
    ;; Update mentee profile
    (map-set mentee-profiles (get mentee session)
      (merge mentee-profile {
        total-sessions-attended: (+ (get total-sessions-attended mentee-profile) u1),
        reputation-score: (+ (get reputation-score mentee-profile) u5),
        last-activity: block-height
      })
    )
    
    ;; Increment total completed sessions
    (var-set total-sessions-completed (+ (var-get total-sessions-completed) u1))

    ;; Award completion rewards
    (unwrap-panic (mint-tokens tx-sender reward-session-completion))
    (unwrap-panic (mint-tokens (get mentee session) reward-session-completion))

    (print {action: "session-completed", session-id: session-id, mentor-id: mentor-id})
    (ok true)
  )
)

;; Rate a completed session
(define-public (rate-session (session-id uint) (quality-score uint) (communication-score uint) (knowledge-score uint) (feedback (string-ascii 256)))
  (let (
    (session (unwrap! (map-get? learning-sessions session-id) err-not-found))
    (mentor-id (get mentor-id session))
    (mentor (unwrap! (map-get? mentors mentor-id) err-not-found))
    (is-mentee (is-eq tx-sender (get mentee session)))
  )
    (asserts! (get completed session) err-session-not-completed)
    (asserts! (or (is-eq tx-sender (get mentee session)) (is-eq tx-sender (get mentor-address mentor))) err-unauthorized)
    (asserts! (and (<= quality-score u5) (<= communication-score u5) (<= knowledge-score u5)) err-invalid-input)
    
    (if is-mentee
      (begin
        (asserts! (not (get mentee-rated session)) err-already-rated)
        (map-set learning-sessions session-id (merge session {mentee-rated: true}))
        
        ;; Update mentor rating
        (let (
          (average-score (/ (+ quality-score communication-score knowledge-score) u3))
          (total-ratings (+ (get total-ratings mentor) u1))
          (current-avg (get average-rating mentor))
          (new-average (/ (+ (* current-avg (get total-ratings mentor)) average-score) total-ratings))
        )
          (map-set mentors mentor-id
            (merge mentor {
              average-rating: new-average,
              total-ratings: total-ratings
            })
          )
          
          ;; Award bonus for high ratings
          (if (>= average-score u4)
            (unwrap-panic (mint-tokens (get mentor-address mentor) reward-high-rating))
            u0
          )
        )
        
        (map-set session-ratings session-id {
          quality-score: quality-score,
          communication-score: communication-score,
          knowledge-score: knowledge-score,
          mentee-feedback: feedback,
          mentor-feedback: ""
        })
      )
      (begin
        (asserts! (not (get mentor-rated session)) err-already-rated)
        (map-set learning-sessions session-id (merge session {mentor-rated: true}))
        
        (match (map-get? session-ratings session-id)
          existing-rating (map-set session-ratings session-id (merge existing-rating {mentor-feedback: feedback}))
          (map-set session-ratings session-id {
            quality-score: u0,
            communication-score: u0,
            knowledge-score: u0,
            mentee-feedback: "",
            mentor-feedback: feedback
          })
        )
      )
    )
    
    (print {action: "session-rated", session-id: session-id, rater: tx-sender})
    (ok true)
  )
)

;; Read-only functions
(define-read-only (get-mentor (mentor-id uint))
  (map-get? mentors mentor-id)
)

(define-read-only (get-mentor-by-address (mentor-address principal))
  (match (map-get? mentor-addresses mentor-address)
    mentor-id (map-get? mentors mentor-id)
    none
  )
)

(define-read-only (get-session (session-id uint))
  (map-get? learning-sessions session-id)
)

(define-read-only (get-session-rating (session-id uint))
  (map-get? session-ratings session-id)
)

(define-read-only (get-mentee-profile (mentee principal))
  (map-get? mentee-profiles mentee)
)

(define-read-only (get-total-sessions)
  (ok (var-get total-sessions-completed))
)

;; Admin functions
(define-public (verify-mentor (mentor-id uint))
  (let (
    (mentor (unwrap! (map-get? mentors mentor-id) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set mentors mentor-id (merge mentor {verified: true}))
    (print {action: "mentor-verified", mentor-id: mentor-id})
    (ok true)
  )
)

(define-public (toggle-mentor-status (mentor-id uint))
  (let (
    (mentor (unwrap! (map-get? mentors mentor-id) err-not-found))
  )
    (asserts! (is-eq tx-sender contract-owner) err-owner-only)
    (map-set mentors mentor-id (merge mentor {active: (not (get active mentor))}))
    (print {action: "mentor-status-toggled", mentor-id: mentor-id, new-status: (not (get active mentor))})
    (ok true)
  )
)