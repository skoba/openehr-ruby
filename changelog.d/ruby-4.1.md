* Ruby 4.1 is now a supported series: CI runs the suite on 3.3, 3.4, 4.0
  and 4.1, and the gem is developed with CRuby 4.1.0. README.rdoc and
  README.ja.rdoc say so. The gemspec's required_ruby_version stays >= 3.3.

Semver: patch. README.rdoc ships in the gem (openehr.gemspec), so the
gem's bytes change; no runtime change and no install-time dependency
change.
