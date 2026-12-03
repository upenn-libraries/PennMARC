# frozen_string_literal: true

module PennMARC
  # Extracts links from MARC 856 (Electronic Location and Access) fields.
  class Link < Helper
    # 856 first indicator (access method): '4' = HTTP
    HTTP_ACCESS = '4'

    # 856 second indicator (relationship to the described item):
    #   '0' = resource, '1' = version of resource
    FULL_TEXT_RELATIONSHIPS = %w[0 1].freeze
    #   '2' = related resource, ' ' or '' = no information provided
    WEB_RELATIONSHIPS = ['2', ' ', ''].freeze

    class << self
      # Full text links from MARC 856 fields.
      # @param record [MARC::Record]
      # @return [Array<Hash{Symbol => String}>] hashes with :text and :url keys
      def full_text_links(record)
        link_fields(record, FULL_TEXT_RELATIONSHIPS).map do |field|
          { text: link_text(field), url: link_url(field) }
        end
      end

      # Web links from MARC 856 fields.
      # @param record [MARC::Record]
      # @return [Array<Hash{Symbol => String, nil}>] hashes with :text, :url and :format keys
      def web_links(record)
        link_fields(record, WEB_RELATIONSHIPS).map do |field|
          {
            id: subfield_values(field, 'g').first,
            url: link_url(field),
            text: subfield_values(field, 'y').first,
            note: join_and_squish(subfield_values(field, 'z')),
            hostname: subfield_values(field, 'a').first,
            coverage: join_and_squish(subfield_values(field, '3'))
          }.compact_blank
        end
      end

      private

      # HTTP 856 fields whose second indicator is one of the given relationships.
      # @param record [MARC::Record]
      # @param relationships [Array<String>] allowed 856 second indicator values
      # @return [Array<MARC::DataField>]
      def link_fields(record, relationships)
        record.fields('856').select do |field|
          field.indicator1 == HTTP_ACCESS && relationships.include?(field.indicator2)
        end
      end

      # Subfield 3 (materials specified) followed by the first z or y (public note / link text).
      # @param field [MARC::DataField]
      # @return [String]
      def link_text(field)
        materials = subfield_values(field, '3')
        note = field.find(&subfield_in?(%w[z y]))&.value
        [*materials, note].compact.join(' ')
      end

      # @param field [MARC::DataField]
      # @return [String]
      def link_url(field)
        url = subfield_values(field, 'u').first || ''
        url.sub(' target=_blank', '')
      end
    end
  end
end
