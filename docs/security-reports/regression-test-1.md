# Regression test 1: vulnerable base image

## Change
Base image changed from `python:3.12-slim` to `python:3.8-slim-buster` on branch `test/vulnerable-base`, submitted as a pull request.

## Expected
The image security gate blocks the change.

## Result
- `image-security` failed at the Trivy step (CRITICAL severity, unfixed findings excluded).
- `test`, `gitleaks` and `checkov` passed, so only the supply-chain check caught it.
- Trivy also warned that Debian 10 is end-of-life, so detection may be incomplete.

## Evidence
- [GitHub Actions run](https://github.com/ishikasharma05/kube-shield-x/actions/runs/45612353291)
- The committed evidence does not include the detailed Trivy report or CVE/package excerpts, so no specific vulnerabilities are claimed here.

## Conclusion
A vulnerable or unsupported base image failed this CI run. To make that a merge gate, configure branch protection to require the `image-security` check.
