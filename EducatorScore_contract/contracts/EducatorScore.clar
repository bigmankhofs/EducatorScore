;; title: EducatorScore
;; version: 1.0.0
;; summary: Blockchain educator reputation contract
;; description: Tracks course completion rates, student outcomes, and knowledge verification via on-chain assessment oracles

;; ==================== TRAITS ====================

;; ==================== CONSTANTS ====================

;; Error codes
(define-constant ERR-NOT-AUTHORIZED (err u100))
(define-constant ERR-EDUCATOR-NOT-FOUND (err u101))
(define-constant ERR-COURSE-NOT-FOUND (err u102))
(define-constant ERR-STUDENT-NOT-ENROLLED (err u103))
(define-constant ERR-ALREADY-ENROLLED (err u104))
(define-constant ERR-COURSE-ALREADY-EXISTS (err u105))
(define-constant ERR-EDUCATOR-ALREADY-EXISTS (err u106))
(define-constant ERR-INVALID-SCORE (err u107))
(define-constant ERR-ASSESSMENT-NOT-FOUND (err u108))
(define-constant ERR-ORACLE-NOT-AUTHORIZED (err u109))
(define-constant ERR-ALREADY-COMPLETED (err u110))
(define-constant ERR-INVALID-INPUT (err u111))

;; Contract owner
(define-constant CONTRACT-OWNER tx-sender)

;; Score bounds
(define-constant MAX-SCORE u100)
(define-constant MIN-SCORE u0)

;; ==================== DATA VARIABLES ====================

;; Counter for unique IDs
(define-data-var educator-id-counter uint u0)
(define-data-var course-id-counter uint u0)
(define-data-var assessment-id-counter uint u0)

;; ==================== DATA MAPS ====================

;; Educator profiles
(define-map educators
    principal
    {
        educator-id: uint,
        name: (string-ascii 64),
        total-courses: uint,
        total-students: uint,
        total-completions: uint,
        reputation-score: uint,
        verified: bool,
        created-at: uint
    }
)

;; Courses created by educators
(define-map courses
    uint
    {
        educator: principal,
        title: (string-ascii 128),
        description: (string-ascii 256),
        enrolled-count: uint,
        completed-count: uint,
        avg-outcome-score: uint,
        active: bool,
        created-at: uint
    }
)

;; Student enrollments
(define-map enrollments
    { course-id: uint, student: principal }
    {
        enrolled-at: uint,
        completed: bool,
        completed-at: uint,
        outcome-score: uint
    }
)

;; On-chain assessments created by oracles
(define-map assessments
    uint
    {
        course-id: uint,
        student: principal,
        oracle: principal,
        score: uint,
        verified: bool,
        created-at: uint
    }
)

;; Authorized assessment oracles
(define-map authorized-oracles
    principal
    {
        name: (string-ascii 64),
        active: bool,
        assessments-submitted: uint
    }
)

;; Track educator courses
(define-map educator-courses
    { educator: principal, index: uint }
    uint
)

;; Track educator course count for iteration
(define-map educator-course-count
    principal
    uint
)

;; ==================== PRIVATE FUNCTIONS ====================

;; Check if caller is contract owner
(define-private (is-contract-owner)
    (is-eq tx-sender CONTRACT-OWNER)
)

;; Check if principal is an authorized oracle
(define-private (is-authorized-oracle (oracle principal))
    (match (map-get? authorized-oracles oracle)
        oracle-data (get active oracle-data)
        false
    )
)

;; Calculate completion rate (returns percentage * 100 for precision)
(define-private (calculate-completion-rate (completions uint) (enrollments-count uint))
    (if (is-eq enrollments-count u0)
        u0
        (/ (* completions u10000) enrollments-count)
    )
)

;; Update educator reputation based on course metrics
(define-private (update-educator-reputation (educator-principal principal))
    (match (map-get? educators educator-principal)
        educator-data
        (let (
            (completion-rate (calculate-completion-rate
                (get total-completions educator-data)
                (get total-students educator-data)))
            (new-reputation (/ completion-rate u100))
        )
        (map-set educators educator-principal
            (merge educator-data { reputation-score: new-reputation })
        )
        true)
        false
    )
)

;; ==================== PUBLIC FUNCTIONS ====================

;; Register as an educator
(define-public (register-educator (name (string-ascii 64)))
    (let (
        (new-id (+ (var-get educator-id-counter) u1))
    )
        (asserts! (is-none (map-get? educators tx-sender)) ERR-EDUCATOR-ALREADY-EXISTS)
        (asserts! (> (len name) u0) ERR-INVALID-INPUT)

        (map-set educators tx-sender {
            educator-id: new-id,
            name: name,
            total-courses: u0,
            total-students: u0,
            total-completions: u0,
            reputation-score: u50,
            verified: false,
            created-at: stacks-block-height
        })

        (var-set educator-id-counter new-id)
        (ok new-id)
    )
)

;; Create a new course (educator only)
(define-public (create-course (title (string-ascii 128)) (description (string-ascii 256)))
    (let (
        (educator-data (unwrap! (map-get? educators tx-sender) ERR-EDUCATOR-NOT-FOUND))
        (new-course-id (+ (var-get course-id-counter) u1))
        (current-course-count (default-to u0 (map-get? educator-course-count tx-sender)))
    )
        (asserts! (> (len title) u0) ERR-INVALID-INPUT)

        (map-set courses new-course-id {
            educator: tx-sender,
            title: title,
            description: description,
            enrolled-count: u0,
            completed-count: u0,
            avg-outcome-score: u0,
            active: true,
            created-at: stacks-block-height
        })

        ;; Update educator stats
        (map-set educators tx-sender
            (merge educator-data { total-courses: (+ (get total-courses educator-data) u1) })
        )

        ;; Track course under educator
        (map-set educator-courses { educator: tx-sender, index: current-course-count } new-course-id)
        (map-set educator-course-count tx-sender (+ current-course-count u1))

        (var-set course-id-counter new-course-id)
        (ok new-course-id)
    )
)

;; Enroll in a course
(define-public (enroll-in-course (course-id uint))
    (let (
        (course-data (unwrap! (map-get? courses course-id) ERR-COURSE-NOT-FOUND))
        (educator-principal (get educator course-data))
        (educator-data (unwrap! (map-get? educators educator-principal) ERR-EDUCATOR-NOT-FOUND))
    )
        (asserts! (get active course-data) ERR-COURSE-NOT-FOUND)
        (asserts! (is-none (map-get? enrollments { course-id: course-id, student: tx-sender })) ERR-ALREADY-ENROLLED)

        ;; Create enrollment
        (map-set enrollments { course-id: course-id, student: tx-sender } {
            enrolled-at: stacks-block-height,
            completed: false,
            completed-at: u0,
            outcome-score: u0
        })

        ;; Update course stats
        (map-set courses course-id
            (merge course-data { enrolled-count: (+ (get enrolled-count course-data) u1) })
        )

        ;; Update educator stats
        (map-set educators educator-principal
            (merge educator-data { total-students: (+ (get total-students educator-data) u1) })
        )

        (ok true)
    )
)

;; Mark course as completed (student self-reports, needs oracle verification)
(define-public (complete-course (course-id uint))
    (let (
        (enrollment-data (unwrap! (map-get? enrollments { course-id: course-id, student: tx-sender }) ERR-STUDENT-NOT-ENROLLED))
        (course-data (unwrap! (map-get? courses course-id) ERR-COURSE-NOT-FOUND))
    )
        (asserts! (not (get completed enrollment-data)) ERR-ALREADY-COMPLETED)

        ;; Update enrollment as completed
        (map-set enrollments { course-id: course-id, student: tx-sender }
            (merge enrollment-data {
                completed: true,
                completed-at: stacks-block-height
            })
        )

        (ok true)
    )
)

;; Authorize an oracle (contract owner only)
(define-public (authorize-oracle (oracle principal) (name (string-ascii 64)))
    (begin
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)
        (asserts! (> (len name) u0) ERR-INVALID-INPUT)

        (map-set authorized-oracles oracle {
            name: name,
            active: true,
            assessments-submitted: u0
        })

        (ok true)
    )
)

;; Deauthorize an oracle (contract owner only)
(define-public (deauthorize-oracle (oracle principal))
    (let (
        (oracle-data (unwrap! (map-get? authorized-oracles oracle) ERR-ORACLE-NOT-AUTHORIZED))
    )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)

        (map-set authorized-oracles oracle
            (merge oracle-data { active: false })
        )

        (ok true)
    )
)

;; Submit assessment score (authorized oracle only)
(define-public (submit-assessment (course-id uint) (student principal) (score uint))
    (let (
        (oracle-data (unwrap! (map-get? authorized-oracles tx-sender) ERR-ORACLE-NOT-AUTHORIZED))
        (course-data (unwrap! (map-get? courses course-id) ERR-COURSE-NOT-FOUND))
        (enrollment-data (unwrap! (map-get? enrollments { course-id: course-id, student: student }) ERR-STUDENT-NOT-ENROLLED))
        (new-assessment-id (+ (var-get assessment-id-counter) u1))
        (educator-principal (get educator course-data))
        (educator-data (unwrap! (map-get? educators educator-principal) ERR-EDUCATOR-NOT-FOUND))
    )
        (asserts! (get active oracle-data) ERR-ORACLE-NOT-AUTHORIZED)
        (asserts! (<= score MAX-SCORE) ERR-INVALID-SCORE)

        ;; Create assessment record
        (map-set assessments new-assessment-id {
            course-id: course-id,
            student: student,
            oracle: tx-sender,
            score: score,
            verified: true,
            created-at: stacks-block-height
        })

        ;; Update enrollment with outcome score
        (map-set enrollments { course-id: course-id, student: student }
            (merge enrollment-data { outcome-score: score })
        )

        ;; Update oracle stats
        (map-set authorized-oracles tx-sender
            (merge oracle-data { assessments-submitted: (+ (get assessments-submitted oracle-data) u1) })
        )

        ;; If student completed the course, update completion stats
        (if (get completed enrollment-data)
            (begin
                ;; Update course completion count and avg score
                (let (
                    (new-completed-count (+ (get completed-count course-data) u1))
                    (current-avg (get avg-outcome-score course-data))
                    (new-avg (/ (+ (* current-avg (get completed-count course-data)) score) new-completed-count))
                )
                    (map-set courses course-id
                        (merge course-data {
                            completed-count: new-completed-count,
                            avg-outcome-score: new-avg
                        })
                    )

                    ;; Update educator completion stats
                    (map-set educators educator-principal
                        (merge educator-data { total-completions: (+ (get total-completions educator-data) u1) })
                    )

                    ;; Update educator reputation
                    (update-educator-reputation educator-principal)
                )
                true
            )
            true
        )

        (var-set assessment-id-counter new-assessment-id)
        (ok new-assessment-id)
    )
)

;; Verify educator (contract owner only)
(define-public (verify-educator (educator-principal principal))
    (let (
        (educator-data (unwrap! (map-get? educators educator-principal) ERR-EDUCATOR-NOT-FOUND))
    )
        (asserts! (is-contract-owner) ERR-NOT-AUTHORIZED)

        (map-set educators educator-principal
            (merge educator-data { verified: true })
        )

        (ok true)
    )
)

;; Deactivate a course (educator only)
(define-public (deactivate-course (course-id uint))
    (let (
        (course-data (unwrap! (map-get? courses course-id) ERR-COURSE-NOT-FOUND))
    )
        (asserts! (is-eq tx-sender (get educator course-data)) ERR-NOT-AUTHORIZED)

        (map-set courses course-id
            (merge course-data { active: false })
        )

        (ok true)
    )
)

;; ==================== READ-ONLY FUNCTIONS ====================

;; Get educator profile
(define-read-only (get-educator (educator-principal principal))
    (map-get? educators educator-principal)
)

;; Get course details
(define-read-only (get-course (course-id uint))
    (map-get? courses course-id)
)

;; Get enrollment details
(define-read-only (get-enrollment (course-id uint) (student principal))
    (map-get? enrollments { course-id: course-id, student: student })
)

;; Get assessment details
(define-read-only (get-assessment (assessment-id uint))
    (map-get? assessments assessment-id)
)

;; Get oracle details
(define-read-only (get-oracle (oracle principal))
    (map-get? authorized-oracles oracle)
)

;; Check if student is enrolled in course
(define-read-only (is-enrolled (course-id uint) (student principal))
    (is-some (map-get? enrollments { course-id: course-id, student: student }))
)

;; Get educator's completion rate (returns percentage * 100)
(define-read-only (get-educator-completion-rate (educator-principal principal))
    (match (map-get? educators educator-principal)
        educator-data
        (ok (calculate-completion-rate
            (get total-completions educator-data)
            (get total-students educator-data)))
        ERR-EDUCATOR-NOT-FOUND
    )
)

;; Get course completion rate (returns percentage * 100)
(define-read-only (get-course-completion-rate (course-id uint))
    (match (map-get? courses course-id)
        course-data
        (ok (calculate-completion-rate
            (get completed-count course-data)
            (get enrolled-count course-data)))
        ERR-COURSE-NOT-FOUND
    )
)

;; Check if oracle is authorized
(define-read-only (is-oracle-authorized (oracle principal))
    (is-authorized-oracle oracle)
)

;; Get educator's reputation score
(define-read-only (get-reputation-score (educator-principal principal))
    (match (map-get? educators educator-principal)
        educator-data (ok (get reputation-score educator-data))
        ERR-EDUCATOR-NOT-FOUND
    )
)

;; Get educator course by index
(define-read-only (get-educator-course-at-index (educator-principal principal) (index uint))
    (map-get? educator-courses { educator: educator-principal, index: index })
)

;; Get total number of courses for an educator
(define-read-only (get-educator-total-courses (educator-principal principal))
    (default-to u0 (map-get? educator-course-count educator-principal))
)

;; Get contract owner
(define-read-only (get-contract-owner)
    CONTRACT-OWNER
)
