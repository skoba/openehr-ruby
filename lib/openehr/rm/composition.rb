# rm::composition
# composition module
# http://www.openehr.org/uml/release-1.0.1/Browsable/_9_0_76d0249_1109005072243_448526_217Report.html
# refs #79
require_relative 'common/archetyped'

module OpenEHR
  module RM
    module Composition
      class Composition < OpenEHR::RM::Common::Archetyped::Locatable
        attr_reader :language, :category, :territory, :composer
        attr_accessor :context
        attr_reader :content
        path_attribute :content, :context

        def initialize(args = { })
          super(args)
          self.language = args[:language]
          self.category = args[:category]
          self.territory = args[:territory]
          self.composer = args[:composer]
          self.content = args[:content]
          self.context = args[:context]
        end

        def language=(language)
          if language.nil?
            raise ArgumentError, 'language is mandatory'
          end
          unless OpenEHR::TerminologyService.valid_code?('ISO_639-1', language.code_string)
            raise ArgumentError, 'language code is invalid'
          end
          @language = language
        end

        def category=(category)
          if category.nil?
            raise ArgumentError, 'category is mandatory'
          end
          unless OpenEHR::TerminologyService.has_code_for_group?('composition category', category.defining_code.code_string)
            raise ArgumentError, 'category code is invalid'
          end
          @category = category
        end

        def territory=(territory)
          if territory.nil?
            raise ArgumentError, 'territory is mandatory'
          end
          @territory = territory
        end

        def composer=(composer)
          if composer.nil?
            raise ArgumentError, 'composer is mandatory'
          end
          @composer = composer
        end

        def content=(content)
          content.each { |item| item.parent = self if item.respond_to?(:parent=) } if content.respond_to?(:each)
          @content = content
        end

        def is_persistent?
          return category.value == 'persistent'
        end
      end

      class EventContext < OpenEHR::RM::Common::Archetyped::Pathable
        attr_reader :start_time, :setting, :participations, :location
        attr_accessor :end_time, :other_context, :health_care_facility
        # other_context is archetyped content, so paths and AQL
        # CONTAINS go into it (#168).
        path_attribute :other_context

        def initialize(args = { })
          super(args)
          self.start_time = args[:start_time]
          self.setting = args[:setting]
          self.end_time = args[:end_time]
          self.participations = args[:participations]
          self.location = args[:location]
          self.other_context = args[:other_context]
          self.health_care_facility = args[:health_care_facility]
        end

        def start_time=(start_time)
          if start_time.nil?
            raise ArgumentError, 'start_time is mandatory'
          end
          @start_time = start_time
        end

        def setting=(setting)
          if setting.nil?
            raise ArgumentError, 'setting is mandatory'
          end
          unless OpenEHR::TerminologyService.has_code_for_group?('event context setting', setting.defining_code.code_string)
            raise ArgumentError, 'setting code is invalid'
          end
          @setting = setting
        end

        def participations=(participations)
          if !participations.nil? and participations.empty?
            raise ArgumentError, 'participations should not be empty'
          end
          @participations = participations
        end

        def location=(location)
          if !location.nil? and location.empty?
            raise ArgumentError, 'location should not be empty'
          end
          @location = location
        end
      end
    end # end of Composition
  end # end of RM
end # end of OpenEHR
