# Checkpoint API Contract (Provisional)

> **Status:** Provisional. This contract is proposed for frontend/backend alignment. Do not treat as final until agreed with the Spring Boot backend.

Base URL: `/api/v1`
Auth: `Authorization: Bearer <access_token>` (except auth endpoints)

## Auth
- `POST /auth/login` `{ email, password }` -> `{ accessToken, refreshToken, user }`
- `POST /auth/register` `{ name, email, password }` -> `{ accessToken, refreshToken, user }`
- `POST /auth/forgot-password` `{ email }` -> `204`
- `GET /users/me` -> `User`
- `PATCH /users/me` -> `User`

`User`: `{ id, name, email, avatarUrl?, jobTitle?, department? }`

## Attendance
- `GET /attendance/days/{date}` (`YYYY-MM-DD`) -> `AttendanceDay`
- `GET /attendance/months/{yyyy-mm}` -> `AttendanceDay[]`
- `POST /attendance/events`
  ```json
  {
    "type": "CHECK_IN|OUT|IN|CHECK_OUT",
    "timestamp": "ISO-8601",
    "location": { "latitude": 0.0, "longitude": 0.0, "accuracyMeters": 0.0 },
    "distanceToOfficeMeters": 0.0,
    "gpsStatus": "VERIFIED|OUTSIDE_GEOFENCE|LOW_ACCURACY|PERMISSION_DENIED|MANUAL_OVERRIDE|UNVERIFIED|GPS_DISABLED|TIMEOUT",
    "note": "optional"
  }
  ```
  -> `AttendanceDay` (updated)
- `POST /attendance/corrections` (reason required) -> `AttendanceDay`
- `DELETE /attendance/events/{id}?reason=...` -> `AttendanceDay`

`AttendanceDay`: `{ date, events: AttendanceEvent[] }`
`AttendanceEvent`: `{ id, type, timestamp, location?, distanceToOfficeMeters?, gpsStatus, note?, manualOverrideReason? }`

## Leave
- `GET /leave?month=YYYY-MM` -> `LeaveRecord[]`
- `POST /leave` `{ date, type, reason? }` -> `LeaveRecord`
- `DELETE /leave/{id}` -> `204`

`type`: `PAID_FULL|PAID_HALF_MORNING|PAID_HALF_AFTERNOON|UNPAID_FULL|UNPAID_HALF`

## Salary
- `GET /salary/config` -> `SalaryConfig`
- `PUT /salary/config` -> `SalaryConfig`
- `GET /salary/monthly?month=YYYY-MM` -> `SalaryBreakdown`

`SalaryConfig` includes: monthlySalary, salaryType (GROSS/NET), workingDaysPerWeek, workingWeekdays, workingHoursPerDay, startTime, endTime, breakMinutes, allowances, bonus, overtime multipliers, late/early deduction policies.

## Office / GPS config
- `GET /settings/office` -> `OfficeLocationConfig`
- `PUT /settings/office` -> `OfficeLocationConfig`

`OfficeLocationConfig`: `{ name, address, latitude, longitude, geofenceRadiusMeters, accuracyThresholdMeters }`

## Monthly lock
- `GET /monthly-locks/{yyyy-mm}` -> `MonthlyLock`
- `POST /monthly-locks/{yyyy-mm}/lock` `{ snapshot }` -> `MonthlyLock`
- `POST /monthly-locks/{yyyy-mm}/unlock` `{ reason }` -> `MonthlyLock`

`MonthlyLock`: `{ year, month, isLocked, lockedAt?, lockedBy?, snapshot?, audit[] }`

## Error shape (proposed)
```json
{ "code": "VALIDATION_ERROR", "message": "Human readable message", "details": {} }
```

## Frontend mapping notes
- Frontend uses repository interfaces so `Mock*Repository` can be swapped with `Api*Repository` without UI changes.
- GPS is captured on-device at tap time; the client sends coordinates + accuracy + computed status/distance for server validation.
- Server remains source of truth for timestamps when backend is connected.
