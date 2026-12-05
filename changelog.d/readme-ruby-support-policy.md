* README: the supported Ruby versions now read 3.3, 3.4 and 4.0 at or
  above the 2026-11-18 security releases (3.3.14, 3.4.13, 4.0.10); 3.2
  and earlier are not supported. The gemspec's required_ruby_version
  stays >= 3.3. README.ja.rdoc follows.

Semver: patch. README.rdoc ships in the gem (openehr.gemspec), so the
gem's bytes change; no runtime change and no install-time dependency
change.
