# DomainTrips Check

Run a [DomainTrips](https://domaintrips.com) check in your GitHub workflow: SSL grade, security headers, DNS health, email deliverability, domain expiry, SEO tags and more. The step fails when the grade or score drops below the level you set, so a broken certificate or a missing header never reaches production unnoticed.

DomainTrips is digital infrastructure intelligence: WHOIS, DNS, SSL, email, security and SEO checks with a score, a letter grade and plain fixes.

## Setup

1. Create a free API key at https://domaintrips.com/api-keys.
2. In your repository, open **Settings → Secrets and variables → Actions** and add it as `DOMAINTRIPS_API_KEY`.

## Examples

### Fail the build when SSL drops below A

```yaml
- uses: DomainTrips/domaintrips-action@v1
  with:
    api-key: ${{ secrets.DOMAINTRIPS_API_KEY }}
    tool: ssl-checker
    input: '{"host":"example.com"}'
    min-grade: A
```

### Check security headers after every deploy

```yaml
- uses: DomainTrips/domaintrips-action@v1
  with:
    api-key: ${{ secrets.DOMAINTRIPS_API_KEY }}
    tool: security-headers
    input: '{"url":"https://example.com"}'
    min-grade: B
```

### Daily domain and email check

```yaml
name: Domain health
on:
  schedule:
    - cron: "0 6 * * *"
  workflow_dispatch:

jobs:
  check:
    runs-on: ubuntu-latest
    steps:
      - uses: DomainTrips/domaintrips-action@v1
        with:
          api-key: ${{ secrets.DOMAINTRIPS_API_KEY }}
          tool: deliverability-checker
          input: '{"domain":"example.com"}'
          min-score: 80
      - uses: DomainTrips/domaintrips-action@v1
        with:
          api-key: ${{ secrets.DOMAINTRIPS_API_KEY }}
          tool: dns-health-checker
          input: '{"domain":"example.com"}'
          min-grade: B
```

### Use the result in later steps

```yaml
- id: whois
  uses: DomainTrips/domaintrips-action@v1
  with:
    api-key: ${{ secrets.DOMAINTRIPS_API_KEY }}
    tool: domain-expiry-checker
    input: '{"domain":"example.com"}'
- run: echo '${{ steps.whois.outputs.result }}' | jq .
```

## Inputs

| Input | Required | Meaning |
|---|---|---|
| `api-key` | yes | Your DomainTrips API key, from a secret. |
| `tool` | yes | The tool to run, for example `ssl-checker`. |
| `input` | yes | The tool input as a JSON object. |
| `min-grade` | no | Fail below this grade, from `A+` to `F`. |
| `min-score` | no | Fail below this score, from 0 to 100. |
| `api-url` | no | Defaults to `https://api.domaintrips.com/v1`. |

Every tool, its input and its live price are listed in the [API docs](https://domaintrips.com/docs) and the [unit list](https://api.domaintrips.com/v1/market/catalog).

## Outputs

| Output | Meaning |
|---|---|
| `result` | The tool's answer as JSON. |
| `grade` | The letter grade, when the tool returns one. |
| `score` | The score, when the tool returns one. |

Each run also writes the grade, the score and the full result to the job summary.

## Cost

Each run uses your normal DomainTrips credits, like any API call. Failed calls are never charged. A free plan is included: https://domaintrips.com/pricing

## Monitoring

For round-the-clock checks with alerts, the same API key also gives you domain and website monitoring through the DomainTrips API: domain and SSL expiry reminders, uptime checks, alerts and webhooks. See https://domaintrips.com/docs.

## License

MIT
