## Task 2: Webhook Handler for Opportunities

### 1. How to decide insert/update/ignore

Step 1: Check if we already processed this exact event
- Use idempotency key: `opportunity_id + updated_at + event type`
- Store in a simple table or cache
- If found, return 200 and ignore

Step 2: Check if opportunity exists
- SELECT from opportunities WHERE opportunity_id = webhook.opportunity.id
- If exists: check if webhook.updated_at > existing.updated_at
  - If yes: UPDATE
  - If no: IGNORE (stale event)
- If not exists: INSERT

Step 3: Use upsert query
```sql
INSERT INTO opportunities (opportunity_id, status, updated_at, contact_id, location_id)
VALUES ($1, $2, $3, $4, $5)
ON CONFLICT (opportunity_id) 
DO UPDATE SET 
  status = EXCLUDED.status,
  updated_at = EXCLUDED.updated_at,
  contact_id = COALESCE(EXCLUDED.contact_id, opportunities.contact_id),
  location_id = COALESCE(EXCLUDED.location_id, opportunities.location_id)
WHERE EXCLUDED.updated_at > opportunities.updated_at;
```

Step 4: Handle missing data
- Don't fail if contact_id or location_id don't exist yet
- Just store them, can link later

### 2. Idempotency key and stale updates

Idempotency key: `opportunity_id|updated_at|event`
- Example: `oppty_123|2025-01-10T04:12:33Z|opportunity.updated`
- Prevents processing same webhook twice

Stale updates prevention:
- The WHERE clause `EXCLUDED.updated_at > opportunities.updated_at` means only newer events update
- If event has older updated_at, the UPDATE part just doesn't run
- This handles out-of-order delivery

Note: Make sure opportunity_id has unique constraint/index

