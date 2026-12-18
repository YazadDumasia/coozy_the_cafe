# Firebase and Supabase security reference

## Firebase
Inspect Firestore, Realtime Database and Storage rules, Cloud Functions, Auth, App Check and Remote Config. Test access as anonymous, ordinary user, owner and privileged role where applicable. Check collection/document ownership and field-level write restrictions.

## Supabase
Inspect RLS on every exposed table/view, grants, policies, RPC functions, Storage policies and Edge Functions. Check both read and write paths and role transitions. Verify service-role credentials never ship to clients.

Do not infer security from the presence of rules alone; evaluate the effective policy and actual operations.
