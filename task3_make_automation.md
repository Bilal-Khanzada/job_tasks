## Task 3: Make.com Automation for GoHighLevel Webhooks

### Scenario Steps

1. **Trigger: Webhook**
   - Set up webhook module to listen at /webhook/opportunity
   - Receives GoHighLevel opportunity events
   - Passes payload to next step

2. **Validation**
   - Check if opportunity.id exists, if not return error
   - Check if updated_at exists, if not return error
   - If missing required fields, stop scenario and log error

3. **Lookup in Supabase**
   - Search opportunities table WHERE opportunity_id = webhook.opportunity.id
   - Store result in a variable (exists or not)

4. **Conditional Logic**
   - If record exists:
     - Compare webhook.updated_at with existing.updated_at
     - If webhook is newer: proceed to update
     - If webhook is older: end scenario (stale event, don't update)
   - If record doesn't exist: proceed to insert

5. **Write to Supabase**
   - Use Supabase module to upsert
   - Map fields: opportunity_id, status, updated_at, contact_id, location_id
   - Use ON CONFLICT logic (or Make's upsert option if available)
   - Only update if webhook.updated_at > existing.updated_at

6. **Error Handling / Retries**
   - Wrap database write in error handler
   - On failure: retry up to 3 times with delay
   - If still fails: log to error table or send notification
   - Use idempotency: check if we already processed this exact event before retrying

### Decisions Made

- **Step 3 (Lookup)**: Decides if record exists
- **Step 4 (Conditional)**: Decides insert vs update vs ignore
- **Step 5 (Write)**: Database constraint prevents duplicates on opportunity_id

### Failure Handling

- Validation failures: Stop immediately, don't retry (bad data)
- Database connection errors: Retry with exponential backoff (3 attempts)
- Timeout errors: Retry same way
- After max retries: Log error details to separate table, send alert
- Use Make's built-in retry settings for HTTP/Supabase modules

### Safe Reprocessing

- Before processing: Check idempotency table/cache using key `opportunity_id|updated_at|event`
- If already processed: Skip entire scenario
- Store idempotency key after successful write
- On retry: Check idempotency first to avoid duplicate writes
- The WHERE clause in upsert (updated_at check) also prevents stale overwrites even if retried

