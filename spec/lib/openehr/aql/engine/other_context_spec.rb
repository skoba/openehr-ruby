# frozen_string_literal: true

require File.dirname(__FILE__) + '/../../../../spec_helper'
require File.dirname(__FILE__) + '/../fixtures/blood_pressure_builder'

# #168, resolution shape (b) enhancement: EVENT_CONTEXT.other_context is
# a path attribute, so AQL paths go into it (SELECT, WHERE, ORDER BY)
# and CONTAINS descends into it. Plan: docs/design/168-aql-other-context-plan.md.
#
# The other_context below is synthetic (hand-authored, design authority:
# the plan's "spec" section): an ITEM_TREE at0001 holding an ELEMENT
# at0002 and a CLUSTER at0003 with an ELEMENT at0004.
describe 'AQL: EVENT_CONTEXT.other_context (#168)' do
  let(:builder) { OpenEHR::AQL::Fixtures::BloodPressureBuilder }
  let(:from) { 'FROM EHR e CONTAINS COMPOSITION c' }
  let(:report_id) { 'c/context/other_context[at0001]/items[at0002]/value/value' }
  let(:first) { with_other_context('R-1', 'first note', systolic: 110) }
  let(:second) { with_other_context('R-2', 'second note', systolic: 130) }
  let(:without) { builder.blood_pressure_composition(systolic: 150, diastolic: 90) }

  def with_other_context(report, detail, systolic: 120)
    builder.blood_pressure_composition(systolic: systolic, diastolic: 80).tap do |composition|
      composition.context.other_context = builder.item_tree('at0001', 'Tree', [
        builder.element('at0002', 'Report ID', builder.text(report)),
        builder.cluster('at0003', 'Detail', [builder.element('at0004', 'Note', builder.text(detail))])
      ])
    end
  end

  def rows(query, compositions)
    OpenEHR::AQL.execute(query, OpenEHR::AQL::Dataset.of_compositions(compositions)).rows
  end

  describe 'the path form' do
    it 'SELECT reads an element, one inside a cluster, and null without other_context' do
      query = "SELECT #{report_id}, c/context/other_context[at0001]/items[at0003]/items[at0004]/value/value #{from}"
      expect(rows(query, [first, without])).to eq [['R-1', 'first note'], [nil, nil]]
    end

    it 'WHERE selects by a value inside other_context' do
      expect(rows("SELECT #{report_id} #{from} WHERE #{report_id} = 'R-2'", [first, second])).to eq [['R-2']]
      expect(rows("SELECT #{report_id} #{from} WHERE #{report_id} = 'R-9'", [first, second])).to eq []
    end

    it 'ORDER BY orders by a value inside other_context' do
      expect(rows("SELECT #{report_id} #{from} ORDER BY #{report_id} DESC", [first, second])).to eq [['R-2'], ['R-1']]
    end
  end

  describe 'CONTAINS' do
    it 'finds an ELEMENT inside other_context from the COMPOSITION' do
      expect(rows("SELECT el/value/value #{from} CONTAINS ELEMENT el[at0002]", [first])).to eq [['R-1']]
    end

    it 'finds a CLUSTER inside other_context' do
      expect(rows("SELECT cl/items[at0004]/value/value #{from} CONTAINS CLUSTER cl[at0003]", [first])).to eq [['first note']]
    end

    it 'finds an ELEMENT from the EVENT_CONTEXT' do
      query = "SELECT el/value/value #{from} CONTAINS EVENT_CONTEXT ec CONTAINS ELEMENT el[at0002]"
      expect(rows(query, [first])).to eq [['R-1']]
    end
  end

  describe "EventContext's PATHABLE methods" do
    it 'declares other_context as its path attribute' do
      expect(OpenEHR::RM::Composition::EventContext.path_attributes).to eq [:other_context]
    end

    it 'lets the COMPOSITION reach and name an item inside other_context' do
      element = first.context.other_context.items.first
      expect(first.items_at_path('/context/other_context[at0001]/items[at0002]')).to eq [element]
      expect(first.path_of_item(element)).to eq '/context/other_context[at0001]/items[at0002]'
    end
  end
end
