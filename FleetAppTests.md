# Fleet App Tests

## Auth Tests
- [ ] Valid login
- [ ] Invalid email format
- [ ] Wrong password
- [ ] Empty fields
- [ ] OTP: correct, incorrect, with spaces, partial input

## Trip Flow Tests
- [ ] Create trip
- [ ] Driver accepts
- [ ] Driver rejects
- [ ] Driver starts trip
- [ ] Trip becomes active
- [ ] Trip completes
- [ ] Trip deleted

### Edge Cases
- [ ] Start without accepting
- [ ] Complete without starting
- [ ] Duplicate trip creation
- [ ] Network failure mid-trip

## Driver Status Tests
- [ ] Available -> On Trip
- [ ] On Trip -> Available
- [ ] Multiple trips assigned

## Map Tests
- [ ] Active trips visible
- [ ] No active trips -> empty state
- [ ] Location updates in real-time
- [ ] Missing lat/lng

## Maintenance Tests
- [ ] Create work order
- [ ] Auto-assign personnel
- [ ] Manual override
- [ ] Status transitions: pending -> in progress -> completed

### Edge Cases
- [ ] No personnel available
- [ ] Duplicate assignment
- [ ] Invalid time estimate

## UI/UX Tests
- [ ] No duplicate back/cancel buttons
- [ ] Dark/light mode consistency
- [ ] Safe area alignment
- [ ] Responsive layout

## Data Integrity Tests
- [ ] Missing driverId
- [ ] Missing vehicleId
- [ ] Orphan trips
- [ ] Deleted but visible data
