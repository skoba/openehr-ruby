# 計画: AQL で EVENT_CONTEXT の other_context の中をたどる

Issue: #168。Refs R-20261129-7。下流: skoba/openehr-rails#141(other_context を保存する)。

形: (b) enhancement。semver: minor の見込み(判定は棚卸しで、中身から)。

## いまの作り(読んだもの、master `6e0277d`)

- `lib/openehr/rm/composition.rb:70-72`: `EventContext < Pathable`。`other_context` は `attr_accessor`。
  `path_attribute` の宣言は無い。COMPOSITION は `path_attribute :content, :context`(`:14`)。
- `lib/openehr/rm/common/archetyped.rb:27-35`: `path_attribute` はクラスごとに足され、下位のクラスに受け継がれる。
  `path_children`(`:45-50`)、`items_at_path`(`:61-74`)、`path_of_item`(`:81-83`、`find_path_to` `:115-135`)は、
  宣言された属性だけをたどる。
- `lib/openehr/aql/engine/path_evaluator.rb:125-128`: 宣言された path_attribute なら `items_at_path` でたどる(述語が使える)。
  そうでなければ `navigate_terminal`(`:167-174`)で、述語があると
  `ExecutionError "path predicates on a non-Pathable value are not supported"`。
- `lib/openehr/aql/engine/contains_resolver.rb:167-182`: CONTAINS は `path_children` で部分木をたどる。
  いまは EVENT_CONTEXT までは入る(`CONTAINS EVENT_CONTEXT ec` は行を返す。実測)が、その下には入らない。
- `lib/openehr/parser/archetype_validator.rb:47-51`: 誤りの場所を `rm_root.path_of_item(value)` で求める。

## 再現(実行。master `6e0277d`、リポジトリの外の一時のスクリプト)

ItemTree `at0001` の中に Element `at0002`(DvText `R-1`)を持つ other_context を、`BloodPressureBuilder` の COMPOSITION に付けた。

| 問い合わせ | 結果 |
|---|---|
| `SELECT c/context/other_context[at0001]/items[at0002]/value/value ...` | `ExecutionError: path predicates on a non-Pathable value are not supported (other_context)` |
| `... WHERE c/context/other_context[at0001]/items[at0002]/value/value = 'R-1'` | 同じ誤り |
| `... CONTAINS COMPOSITION c CONTAINS ELEMENT el[at0002]` | `[]` |
| `SELECT ec/start_time/value ... CONTAINS COMPOSITION c CONTAINS EVENT_CONTEXT ec` | 行を返す |

openehr-rails の `docs/reports/0.15.x-log.md` R3(openehr-rails master `b129fc1` で読んだ)の実測と同じ。

## 仕様と EHRbase

- **AQL(QUERY Release-1.1.0、3.13.2.2 Containment)**: CONTAINS は「親と子の階層の関係」を表すとだけ書く。
  どの RM の属性をたどるか、EVENT_CONTEXT や other_context に入るかは書いていない(読んだ。言及が無い)。
  階層は RM が決める(5.1)。RM では、other_context は EVENT_CONTEXT の属性で、archetype で制約される ITEM_STRUCTURE。
- **EHRbase**(ehrbase/ehrbase の HEAD `326f023` を読んだ):
  - パスの形 `c/context/other_context[at0004]/items[at0014]/value` を、AQL のテストで使う
    (`aql-engine/src/test/java/org/ehrbase/openehr/aqlengine/asl/AqlSqlLayerTest.java`)。
  - `FROM EVENT_CONTEXT c CONTAINS ELEMENT e` を、対応する問い合わせの一覧に入れている
    (`aql-engine/src/test/java/.../featurecheck/AqlQueryFeatureCheckTest.java` の `ensureQuerySupported`)。
  - 構造の表で、ITEM_TREE の親に EVENT_CONTEXT を挙げる(`rm-db-format/.../StructureRmType.java`)。
    つまり other_context の中は、COMPOSITION の部分木の一部として CONTAINS の対象になる(推論。表の読みによる。動かしてはいない)。

## 決めること

1. **`EventContext` に `path_attribute :other_context` を足す**。これが唯一の lib の変更。
   - AQL のパスの形は、SELECT・WHERE・ORDER BY のどれでも、ほかの path_attribute と同じ道(`items_at_path` と述語)でたどる。
   - CONTAINS は、`path_children` を使うので、other_context の中の CLUSTER・ELEMENT にも入る。
     `COMPOSITION c CONTAINS ELEMENT el[at0002]` と `EVENT_CONTEXT ec CONTAINS ELEMENT el` が当たる。
     仕様は決めていないが、RM の階層の中にあり、EHRbase と同じ。入らないようにするには、CONTAINS だけ別の道を作ることになる。
2. **PATHABLE のメソッドへの影響**(公開 API の挙動が変わる。計画に入れる):
   - `EventContext.path_attributes` は `[]` から `[:other_context]` になる。`path_children` に other_context が入る(nil のときは入らない)。
   - `Composition#items_at_path('/context/other_context[at0001]/items[at0002]')` が要素を返す(いまは `[]`)。
   - `Composition#path_of_item(other_context の中の要素)` がパスを返す(いまは nil)。
     ArchetypeValidator の誤りの場所も、other_context の中ならパスが付くようになる。
3. **やらないこと**: EVENT_CONTEXT のほかの属性(participations、location、health_care_facility)は足さない。
   `end_time`・`setting`・`start_time` は、いまのまま TYPED_TERMINAL_HOPS で引く。

## 名前の衝突の確かめ(CLAUDE.md の決まり)

`path_attribute` は、クラスごとの宣言で、クラスをまたぐ登録ではない(`archetyped.rb:27-35`)。
それでも確かめた: `grep -rn other_context lib` は `composition.rb:72` と `:81` だけ。ほかのクラスに同じ名前は無い。
TYPED_TERMINAL_HOPS と ALLOWED_TERMINAL_HOPS には足さない。

## spec(Red から)

新しい spec `spec/lib/openehr/aql/engine/other_context_spec.rb`。fixture は spec の中で、`BloodPressureBuilder` の
COMPOSITION に other_context(ItemTree `at0001`、Element `at0002` と、CLUSTER `at0003` の中の Element `at0004`)を付けて作る。
fixture の名前と at-code は、作った値だと分かるもの。

- SELECT: `c/context/other_context[at0001]/items[at0002]/value/value` は `R-1`。CLUSTER の中の要素も引ける。
  other_context の無い COMPOSITION では null。
- WHERE: `= 'R-1'` で選ばれ、`= 'R-2'` で選ばれない。
- ORDER BY: その値で並ぶ。
- CONTAINS: `COMPOSITION c CONTAINS ELEMENT el[at0002]`、`CONTAINS CLUSTER cl[at0003]`、`EVENT_CONTEXT ec CONTAINS ELEMENT el` が当たる。
- PATHABLE: `EventContext.path_attributes == [:other_context]`、`Composition#items_at_path`、`Composition#path_of_item`。

## 文書と変更履歴

- README の英語版と日本語版: #156 で足した段落に、other_context のパスと、CONTAINS がその中に入ることを書く。
- `changelog.d/168-aql-other-context.md`: minor の見込み。PATHABLE の挙動の変化(2 の 3 つ)を書く。
