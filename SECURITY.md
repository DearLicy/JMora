# Security Policy

## Supported versions

Security fixes target the latest release and `main`.

## Reporting a vulnerability

Do not open a public issue for a credential leak, token/cookie exposure, arbitrary code execution, unsafe proxy handling, or an authentication bypass. Use GitHub's private **Report a vulnerability** flow in the repository Security tab.

Please include:

- affected version and platform;
- minimal reproduction;
- expected and actual behavior;
- relevant sanitized logs;
- suggested severity.

Never include a live password, JWT, `AVS` cookie, proxy credential or private account identifier. If such data is required to explain the issue, replace it with a synthetic value and state that it was redacted.

## Scope notes

JMora is a third-party client. Security reports about the upstream service, content ownership or account policy should be directed to the appropriate upstream owner. This repository does not host or redistribute comic content.
