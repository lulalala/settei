# Using Settei with Spinel

[Spinel](https://github.com/matz/spinel) is an ahead-of-time Ruby compiler. Settei
compiles and runs under it. This page lists what you need to know.

Tested with Spinel `2026.11.29` and ActiveSupport 8.1. Other combinations may
behave differently.

## Build and test

Settei gets indifferent key access (`config[:foo]` or `config["foo"]`) from
ActiveSupport's `with_indifferent_access`, on every engine. Spinel compiles the
real ActiveSupport, so the compiler needs ActiveSupport on its include path:

```
cd spinel
spin test -- -I "$(bundle exec ruby -e 'puts Gem.loaded_specs["activesupport"].full_gem_path')/lib"
```

The same `-I` flag works for `spin build`, `spin run` and `spinel`.

`spin.toml` can't declare this dependency, because the package index has no
ActiveSupport entry and a path dependency would be machine-specific.

### If ActiveSupport is missing

Settei has a `rescue LoadError` fallback that leaves keys as they are. Under
Spinel:

- `spinel` compiles without any warning.
- `spin` fails at the `require` step, since it is strict.
- Symbol lookups return `nil` or raise `KeyError`, for example
  `KeyError: key not found: :answer`.

If a symbol lookup fails on a Spinel build, check the `-I` flag first.

## Loading config

- Use `Settei::Loaders::SimpleLoader` with an explicit `dir:`. It reads YAML with
  `File.read`.
- Spinel has no runtime `require`. Everything must be required at the top level
  of your program, with a literal path.
- The Spinel package lives in `spinel/`, with its own `spin.toml` and a
  `settei.rb` that forwards to `lib/settei`. It lets Spinel resolve
  `require "settei"`. Run `spin` commands from that directory.
- To use it from another Spinel project, add it as a path dependency:
  `spin add settei --path /path/to/settei/spinel`. A git dependency is
  untested, because the package is not at the repo root.
- Optional extensions such as `settei/extensions/host_url` are not reachable by
  that package path. Require them relative to the file instead, for example
  `require_relative "/path/to/settei/lib/settei/extensions/host_url"`.
- If you use `YAML.safe_load(permitted_classes: [Symbol], aliases: true)` in your
  own code, we haven't checked whether Spinel supports those options.

## Things that differ from CRuby

- **String literals are frozen.** `url = ''; url << x` raises `FrozenError`. Use
  `+''` or `String.new`. `Settei::Extensions::HostUrl` already does this.
- **`merge(*args, &block)`** (a splat together with a block) miscompiles on the
  tested Spinel build. Settei's own `merge` takes a splat but no block, which
  works. Avoid the combination in code you compile.
- **No module named by an expression.** `include X.const_get(...)` is refused.
  Use a literal constant.
- **`RUBY_ENGINE == "spinel"`** is decided at compile time. The pruned branch's
  `require`s are never resolved.

## Verified behaviour

The Spinel test in `test/settei_test.rb` produces output identical to CRuby
(`test/settei_test.rb.expected`). It covers loading, `dig`, `fetch`, multi-hash
`merge`, `merge!` and the host URL helpers.

A replay of a real Rails app's usage also matched CRuby line for line. That
usage includes `dig(:board, :reply_omit_condition).dig(:n_recent_only)` and
`config.dig(:prune)[:selector_class]`, so nested hashes stay indifferent.
