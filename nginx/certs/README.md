# Cloudflare Origin CA Certificate

These certificates are used for the connection between Cloudflare CDN and your server.
They are NOT used for REALITY (which handles TLS itself).

## How to get the certificate

1. Go to Cloudflare Dashboard -> your domain -> SSL/TLS -> Origin Server
2. Click "Create Certificate"
3. Keep the default settings:
   - Generate private key and CSR with Cloudflare
   - RSA (2048)
   - Hostnames: `*.yourdomain.com`, `yourdomain.com`
   - Certificate Validity: 15 years
4. Click "Create"
5. Save the **Origin Certificate** as `cert.pem` in this directory
6. Save the **Private Key** as `key.pem` in this directory

## File placement

```
nginx/certs/
├── cert.pem    # Origin Certificate
└── key.pem     # Private Key
```

## Important

- These files are in .gitignore — never commit them
- These certificates ONLY work when traffic passes through Cloudflare (orange cloud ON)
- Direct access to the server IP will NOT use these certs (REALITY handles that)
