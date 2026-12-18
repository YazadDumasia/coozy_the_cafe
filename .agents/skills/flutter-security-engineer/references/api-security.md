# API and backend security reference

Review authentication and authorization on every endpoint, including alternate routes, background jobs, GraphQL resolvers, WebSocket messages, exports and administrative operations.

Prioritize:
- BOLA/IDOR and function/property-level authorization
- Server-side validation and mass assignment
- Rate limiting and resource consumption
- Session/token lifecycle and revocation
- Injection and unsafe deserialization
- SSRF and redirect validation
- Upload/download authorization and content validation
- Webhook signature verification and replay protection
- Idempotency and transaction integrity
- Error handling and sensitive logging

A secure Flutter client cannot compensate for missing server-side authorization.
