;; HealthForge - Decentralized medical records and healthcare access management system
;; Smart Contract for Stacks Blockchain

;; Contract constants
(define-constant contract-administrator tx-sender)
(define-constant err-administrator-only (err u600))
(define-constant err-insufficient-credentials (err u601))
(define-constant err-record-not-found (err u602))
(define-constant err-department-not-exists (err u603))
(define-constant err-patient-assignment-conflict (err u604))
(define-constant err-consultation-forbidden (err u605))
(define-constant err-medical-protocol-violation (err u606))
(define-constant err-facility-quarantined (err u607))
(define-constant err-invalid-input (err u608))

;; Data variables
(define-data-var medical-record-counter uint u0)
(define-data-var department-hierarchy-counter uint u0)
(define-data-var consultation-window uint u144) ;; ~24 hours in blocks
(define-data-var clinical-directive-counter uint u0)

;; Core data structures
(define-map medical-records
  { record-id: uint }
  {
    patient-identifier: (string-ascii 50),
    clinical-specialty: (string-ascii 100),
    treatment-priority: uint,
    record-creator: principal,
    creation-timestamp: uint,
    is-transferable: bool,
    record-expiry: (optional uint),
    clinical-notes: (string-ascii 200)
  }
)

(define-map department-hierarchy
  { department-id: uint }
  {
    department-name: (string-ascii 50),
    medical-authority-level: uint,
    parent-department: (optional uint),
    record-access-list: (list 50 uint),
    department-head: principal,
    max-staff: uint,
    current-staff: uint,
    consultation-enabled: bool,
    department-operational: bool
  }
)

(define-map staff-assignments
  { practitioner: principal, department-id: uint }
  {
    appointed-by: principal,
    appointment-date: uint,
    contract-end: (optional uint),
    certification-level: uint,
    appointment-details: (string-ascii 150),
    assignment-status: bool,
    last-consultation: uint
  }
)

(define-map consultation-referrals
  { referring-practitioner: principal, consulting-practitioner: principal, record-id: uint }
  {
    referral-date: uint,
    consultation-deadline: uint,
    referral-conditions: (string-ascii 100),
    discharge-authority: principal,
    referral-active: bool
  }
)

(define-map facility-quarantines
  { facility-id: (string-ascii 100) }
  {
    quarantine-officer: principal,
    quarantine-duration: uint,
    quarantine-rationale: (string-ascii 150),
    quarantine-start: uint,
    clearance-protocol: (string-ascii 200)
  }
)

(define-map clinical-directives
  { directive-id: uint }
  {
    directive-issuer: principal,
    directive-type: (string-ascii 30),
    target-department: (optional uint),
    target-record: (optional uint),
    clinical-guidelines: (string-ascii 300),
    endorsement-count: uint,
    objection-count: uint,
    directive-expiry: uint,
    implementation-status: bool
  }
)

;; Private utility functions
(define-private (increment-record-counter)
  (let ((current-counter (var-get medical-record-counter)))
    (var-set medical-record-counter (+ current-counter u1))
    (+ current-counter u1)
  )
)

(define-private (increment-department-counter)
  (let ((current-counter (var-get department-hierarchy-counter)))
    (var-set department-hierarchy-counter (+ current-counter u1))
    (+ current-counter u1)
  )
)

(define-private (increment-directive-counter)
  (let ((current-counter (var-get clinical-directive-counter)))
    (var-set clinical-directive-counter (+ current-counter u1))
    (+ current-counter u1)
  )
)

(define-private (has-record-access (practitioner principal) (record-id uint))
  (let ((assignment-exists (is-some (map-get? staff-assignments { practitioner: practitioner, department-id: u1 }))))
    ;; Simplified check - in production would iterate through practitioner's departments
    assignment-exists
  )
)

(define-private (validate-authority-level (department-id uint) (required-level uint))
  (match (map-get? department-hierarchy { department-id: department-id })
    department-data (>= (get medical-authority-level department-data) required-level)
    false
  )
)

(define-private (is-department-head (practitioner principal) (department-id uint))
  (match (map-get? department-hierarchy { department-id: department-id })
    department-data (is-eq practitioner (get department-head department-data))
    false
  )
)

(define-private (is-record-expired (record-id uint))
  (match (map-get? medical-records { record-id: record-id })
    record-data
    (match (get record-expiry record-data)
      expiry-timestamp (> block-height expiry-timestamp)
      false
    )
    true
  )
)

;; Input validation functions
(define-private (validate-string-not-empty (str (string-ascii 300)))
  (> (len str) u0)
)

(define-private (validate-priority-level (priority uint))
  (and (>= priority u1) (<= priority u5))
)

(define-private (validate-authority-level-range (level uint))
  (and (>= level u1) (<= level u10))
)

(define-private (validate-max-staff (staff-count uint))
  (and (> staff-count u0) (<= staff-count u1000))
)

(define-private (validate-duration (duration uint))
  (and (> duration u0) (<= duration u1000000)) ;; reasonable block range
)

(define-private (validate-consultation-window (window uint))
  (and (>= window u1) (<= window u1440)) ;; 1 block to ~10 days
)

;; Core healthcare management functions

;; Create a new medical record
(define-public (create-medical-record 
  (patient-identifier (string-ascii 50))
  (clinical-specialty (string-ascii 100))
  (treatment-priority uint)
  (is-transferable bool)
  (record-expiry (optional uint))
  (clinical-notes (string-ascii 200)))
  (let ((record-id (increment-record-counter)))
    ;; Input validation
    (asserts! (validate-string-not-empty patient-identifier) err-invalid-input)
    (asserts! (validate-string-not-empty clinical-specialty) err-invalid-input)
    (asserts! (validate-priority-level treatment-priority) err-invalid-input)
    (asserts! (validate-string-not-empty clinical-notes) err-invalid-input)
    ;; Validate expiry if provided
    (match record-expiry
      expiry (asserts! (> expiry block-height) err-invalid-input)
      true
    )
    
    (map-set medical-records
      { record-id: record-id }
      {
        patient-identifier: patient-identifier,
        clinical-specialty: clinical-specialty,
        treatment-priority: treatment-priority,
        record-creator: tx-sender,
        creation-timestamp: block-height,
        is-transferable: is-transferable,
        record-expiry: record-expiry,
        clinical-notes: clinical-notes
      }
    )
    (ok record-id)
  )
)

;; Establish department in the hierarchy
(define-public (establish-department
  (department-name (string-ascii 50))
  (medical-authority-level uint)
  (parent-department (optional uint))
  (max-staff uint)
  (consultation-enabled bool))
  (let ((department-id (increment-department-counter)))
    ;; Input validation
    (asserts! (validate-string-not-empty department-name) err-invalid-input)
    (asserts! (validate-authority-level-range medical-authority-level) err-invalid-input)
    (asserts! (validate-max-staff max-staff) err-invalid-input)
    ;; Validate parent department if provided
    (match parent-department
      parent-id (asserts! (is-some (map-get? department-hierarchy { department-id: parent-id })) err-department-not-exists)
      true
    )
    
    (map-set department-hierarchy
      { department-id: department-id }
      {
        department-name: department-name,
        medical-authority-level: medical-authority-level,
        parent-department: parent-department,
        record-access-list: (list),
        department-head: tx-sender,
        max-staff: max-staff,
        current-staff: u0,
        consultation-enabled: consultation-enabled,
        department-operational: true
      }
    )
    (ok department-id)
  )
)

;; Grant record access to department
(define-public (grant-department-record-access 
  (department-id uint)
  (record-id uint))
  (let ((department-data (unwrap! (map-get? department-hierarchy { department-id: department-id }) err-department-not-exists))
        (record-data (unwrap! (map-get? medical-records { record-id: record-id }) err-record-not-found)))
    ;; Input validation
    (asserts! (> department-id u0) err-invalid-input)
    (asserts! (> record-id u0) err-invalid-input)
    
    (if (or (is-eq tx-sender contract-administrator) 
            (is-department-head tx-sender department-id))
      (let ((updated-access (unwrap-panic (as-max-len? 
            (append (get record-access-list department-data) record-id) u50))))
        (map-set department-hierarchy
          { department-id: department-id }
          (merge department-data { record-access-list: updated-access })
        )
        (ok true)
      )
      err-insufficient-credentials
    )
  )
)

;; Assign practitioner to department
(define-public (assign-practitioner-to-department
  (practitioner principal)
  (department-id uint)
  (contract-end (optional uint))
  (appointment-details (string-ascii 150)))
  (let ((department-data (unwrap! (map-get? department-hierarchy { department-id: department-id }) err-department-not-exists)))
    ;; Input validation
    (asserts! (> department-id u0) err-invalid-input)
    (asserts! (validate-string-not-empty appointment-details) err-invalid-input)
    ;; Validate contract end if provided
    (match contract-end
      end-date (asserts! (> end-date block-height) err-invalid-input)
      true
    )
    
    (if (or (is-eq tx-sender contract-administrator) 
            (is-department-head tx-sender department-id))
      (if (< (get current-staff department-data) (get max-staff department-data))
        (begin
          (map-set staff-assignments
            { practitioner: practitioner, department-id: department-id }
            {
              appointed-by: tx-sender,
              appointment-date: block-height,
              contract-end: contract-end,
              certification-level: u0,
              appointment-details: appointment-details,
              assignment-status: true,
              last-consultation: block-height
            }
          )
          (map-set department-hierarchy
            { department-id: department-id }
            (merge department-data { current-staff: (+ (get current-staff department-data) u1) })
          )
          (ok true)
        )
        err-patient-assignment-conflict
      )
      err-insufficient-credentials
    )
  )
)

;; Discharge practitioner from department
(define-public (discharge-practitioner
  (practitioner principal)
  (department-id uint))
  (let ((department-data (unwrap! (map-get? department-hierarchy { department-id: department-id }) err-department-not-exists))
        (assignment-data (unwrap! (map-get? staff-assignments { practitioner: practitioner, department-id: department-id }) err-record-not-found)))
    ;; Input validation
    (asserts! (> department-id u0) err-invalid-input)
    
    (if (or (is-eq tx-sender contract-administrator) 
            (is-department-head tx-sender department-id)
            (is-eq tx-sender (get appointed-by assignment-data)))
      (begin
        (map-set staff-assignments
          { practitioner: practitioner, department-id: department-id }
          (merge assignment-data { assignment-status: false })
        )
        (map-set department-hierarchy
          { department-id: department-id }
          (merge department-data { current-staff: (- (get current-staff department-data) u1) })
        )
        (ok true)
      )
      err-insufficient-credentials
    )
  )
)

;; Close consultation referral
(define-public (close-consultation-referral
  (consulting-practitioner principal)
  (record-id uint))
  (let ((referral-data (unwrap! (map-get? consultation-referrals 
    { referring-practitioner: tx-sender, consulting-practitioner: consulting-practitioner, record-id: record-id }) err-record-not-found)))
    ;; Input validation
    (asserts! (> record-id u0) err-invalid-input)
    
    (if (is-eq tx-sender (get discharge-authority referral-data))
      (begin
        (map-set consultation-referrals
          { referring-practitioner: tx-sender, consulting-practitioner: consulting-practitioner, record-id: record-id }
          (merge referral-data { referral-active: false })
        )
        (ok true)
      )
      err-insufficient-credentials
    )
  )
)

;; Issue clinical directive
(define-public (issue-clinical-directive
  (directive-type (string-ascii 30))
  (target-department (optional uint))
  (target-record (optional uint))
  (clinical-guidelines (string-ascii 300))
  (directive-duration uint))
  (let ((directive-id (increment-directive-counter)))
    ;; Input validation
    (asserts! (validate-string-not-empty directive-type) err-invalid-input)
    (asserts! (validate-string-not-empty clinical-guidelines) err-invalid-input)
    (asserts! (validate-duration directive-duration) err-invalid-input)
    ;; Validate target department if provided
    (match target-department
      dept-id (asserts! (is-some (map-get? department-hierarchy { department-id: dept-id })) err-department-not-exists)
      true
    )
    ;; Validate target record if provided
    (match target-record
      rec-id (asserts! (is-some (map-get? medical-records { record-id: rec-id })) err-record-not-found)
      true
    )
    
    (map-set clinical-directives
      { directive-id: directive-id }
      {
        directive-issuer: tx-sender,
        directive-type: directive-type,
        target-department: target-department,
        target-record: target-record,
        clinical-guidelines: clinical-guidelines,
        endorsement-count: u0,
        objection-count: u0,
        directive-expiry: (+ block-height directive-duration),
        implementation-status: false
      }
    )
    (ok directive-id)
  )
)

;; Read-only functions for healthcare verification

;; Check if practitioner has record access
(define-read-only (verify-record-access (practitioner principal) (record-id uint))
  (has-record-access practitioner record-id)
)

;; Get medical record details
(define-read-only (get-record-details (record-id uint))
  (map-get? medical-records { record-id: record-id })
)

;; Get department information
(define-read-only (get-department-details (department-id uint))
  (map-get? department-hierarchy { department-id: department-id })
)

;; Get practitioner's assignment details
(define-read-only (get-assignment-details (practitioner principal) (department-id uint))
  (map-get? staff-assignments { practitioner: practitioner, department-id: department-id })
)

;; Check consultation referral status
(define-read-only (get-referral-status (referring-practitioner principal) (consulting-practitioner principal) (record-id uint))
  (map-get? consultation-referrals { referring-practitioner: referring-practitioner, consulting-practitioner: consulting-practitioner, record-id: record-id })
)

;; Get facility quarantine status
(define-read-only (get-quarantine-status (facility-id (string-ascii 100)))
  (map-get? facility-quarantines { facility-id: facility-id })
)

;; Get clinical directive details
(define-read-only (get-directive-details (directive-id uint))
  (map-get? clinical-directives { directive-id: directive-id })
)

;; Get current consultation window
(define-read-only (get-consultation-window)
  (var-get consultation-window)
)

;; Get total medical records count
(define-read-only (get-total-records)
  (var-get medical-record-counter)
)

;; Get total departments count
(define-read-only (get-total-departments)
  (var-get department-hierarchy-counter)
)

;; Get total directives count
(define-read-only (get-total-directives)
  (var-get clinical-directive-counter)
)

;; Validate authority level access
(define-read-only (validate-authority-access (department-id uint) (required-level uint))
  (validate-authority-level department-id required-level)
)

;; Check if practitioner is department head
(define-read-only (check-department-head (practitioner principal) (department-id uint))
  (is-department-head practitioner department-id)
)

;; Check if record is expired
(define-read-only (check-record-expiry (record-id uint))
  (is-record-expired record-id)
)