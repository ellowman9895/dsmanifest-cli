# dsmanifest-cli

Hashes every dataset shard under a directory and writes a JSON manifest so an
experiment can be replayed against an exact byte-for-byte snapshot.

```
bin/dsmanifest --root ./data --config config/manifest.yml
```

Digests default to sha256 and are read from a small YAML config file. Pass
`--dry-run` to print the manifest without writing it. Run the checks with
`bash tests/run_tests.sh`.
