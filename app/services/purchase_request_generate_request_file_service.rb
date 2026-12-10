# frozen_string_literal: true

# Generates the purchase request file for a purchase request
class PurchaseRequestGenerateRequestFileService # rubocop:disable Metrics/ClassLength
  extend PdfHelper # gives us _write_line, _add_footer, _add_stamp, ensure_space as class methods

  LETTERHEAD = 'app/assets/images/GHII-Letterhead.png'
  NBSP = Prawn::Text::NBSP
  SIGNOFF_GAP = 300
  SIGNATURE_GAP = 30 # space left above the signature line for signing
  SIGNOFF_FONT_SIZE = 10
  SIGNATURE_FONT_FAMILY = 'Signature'
  SIGNATURE_FONT_FILE = 'app/assets/fonts/MrsSaintDelafield-Regular.ttf'
  SIGNATURE_FONT_SIZE = 24
  STAMP_Y = 160
  STAMP_WIDTH = 180

  # Item No, Item, Description, Budget Line, Unit Price, Total. Adds up to the page width (595 - 2 * 40 margin = 515).
  ITEM_COLUMN_WIDTHS = [34, 115, 165, 70, 65, 66].freeze

  # Taxes listed under the items, in this order. Each one is a global property, so the rate is the same for every
  # item and the rows do not depend on the items at all.
  TAX_CHARGES = %w[levy.rate vat.rate].freeze

  class << self
    def generate_signed_purchase_request(purchase_request:, token:, output_path:)
      _build_purchase_request(purchase_request:, token:, output_path:, signed: true)
    end

    # Same document without the token and stamp, with signature lines and blank date lines to fill in by hand.
    def generate_unsigned_purchase_request(purchase_request:, output_path:)
      _build_purchase_request(purchase_request:, output_path:, signed: false)
    end

    private

    def _build_purchase_request(purchase_request:, output_path:, signed:, token: nil) # rubocop:disable Metrics/AbcSize,Metrics/MethodLength
      data = _purchase_request_data(purchase_request, token:)
      text = data[:text]
      info_rows = signed ? data[:info] : data[:info].reject { |label, _value| label == text[:token_label] }

      Prawn::Document.generate(output_path, page_size: 'A4', page_layout: :portrait,
                                            left_margin: 40, right_margin: 40) do |pdf|
        pdf.image LETTERHEAD, width: pdf.bounds.width
        pdf.move_down 20
        # kerning: false keeps the 18pt title out of Prawn's width cache, which would otherwise make the same
        # words ("Purchase", "Request") look too wide in the 10pt info table labels and truncate them.
        pdf.text text[:title], size: 18, style: :bold, align: :center, kerning: false
        pdf.move_down 20

        _add_info_table(pdf:, rows: info_rows)
        _add_items_table(pdf:, items: data[:items], summary_rows: data[:summary_rows], text:)

        _add_signoff_section(pdf:, signoffs: data[:signoffs], text:, signed:)

        _add_footer(pdf:)
        _add_stamp(pdf:, y: STAMP_Y, width: STAMP_WIDTH) if signed
      end

      output_path
    end

    # Label, colon and value are separate columns so every colon lines up.
    # The label column is kept wide on purpose: Prawn caches word widths without the font size, so after the
    # 18pt title a word that also appears in a label can be measured too wide in this 10pt table and wrap.
    def _add_info_table(pdf:, rows:)
      table_rows = rows.map { |label, value| [label, ':', value] }

      pdf.table(table_rows, column_widths: [155, 12, pdf.bounds.width - 167],
                            cell_style: { borders: [], padding: [3, 5], size: 10 }) do
        columns(0..1).font_style = :bold
        column(0).padding = [3, 0, 3, 5]
        column(1).padding = [3, 0]
      end
      pdf.move_down 15
    end

    # The items, then one row per tax (levy, VAT) and the total, all in the same table.
    # Unit price and totals are left blank for now.
    def _add_items_table(pdf:, items:, summary_rows:, text:)
      pdf.move_down 20
      ensure_space(pdf:, required_height: 120)
      pdf.move_down 8

      pdf.table(_items_table_data(items, summary_rows, text), column_widths: ITEM_COLUMN_WIDTHS, header: true,
                                                              cell_style: { size: 9 }) do
        row(0).font_style = :bold
        row(0).background_color = 'EEEEEE'
        columns(4..5).align = :right
      end
      pdf.move_down 30
    end

    def _items_table_data(items, summary_rows, text)
      item_rows = items.map do |item|
        [item[:number].to_s, item[:name].to_s, item[:description].to_s, item[:budget_line].to_s, '', '']
      end

      [text[:item_headers]] + item_rows + _summary_table_rows(summary_rows, text)
    end

    # The label spans every column except the last so it sits right-aligned next to the (blank) amount.
    # The summary rows (taxes and total) have no borders, so they read as a block under the items grid.
    #   Levy (1%)
    #   VAT (17.5%)
    #   Total
    def _summary_table_rows(summary_rows, text) # rubocop:disable Metrics/MethodLength
      label_span = text[:item_headers].size - 1

      rows = summary_rows.map do |label|
        [
          { content: label, colspan: label_span, align: :right, borders: [] },
          { content: '', borders: [] }
        ]
      end

      rows << [
        { content: text[:total_label], colspan: label_span, align: :right, font_style: :bold,
          background_color: 'EEEEEE', borders: [] },
        { content: '', background_color: 'EEEEEE', borders: [] }
      ]
    end

    # Each person gets a name/date line and a signature line, the same layout signed or not:
    #   Requested By:  Name              Date Requested: 10 December 2026   (a blank line to fill in when unsigned)
    #   Signature: Name                                                     (the name in a signature font when signed)
    def _add_signoff_section(pdf:, signoffs:, text:, signed:) # rubocop:disable Metrics/AbcSize,Metrics/MethodLength
      pdf.move_down 20
      pdf.font_families.update(SIGNATURE_FONT_FAMILY => { normal: SIGNATURE_FONT_FILE }) if signed

      signoffs.each do |label, name, date_label, date|
        ensure_space(pdf:, required_height: 52) # keep each full name/signature/date block above the footer zone

        pdf.font_size(SIGNOFF_FONT_SIZE) do
          name_baseline = pdf.cursor - pdf.font.ascender
          pdf.draw_text "#{label}: #{NBSP}#{name || text[:unavailable_value]}", at: [0, name_baseline]
          _add_date_field(pdf:, label: date_label, date:, baseline: name_baseline, text:, signed:)

          signature_baseline = name_baseline - SIGNATURE_GAP
          line_start = _blank_field(pdf:, label: "#{text[:signature_label]}:", x: 0, baseline: signature_baseline,
                                    line_end: SIGNOFF_GAP - 40)
          _draw_signature(pdf:, name:, x: line_start, baseline: signature_baseline) if signed && name

          pdf.move_cursor_to signature_baseline - 22
        end
      end
    end

    def _add_date_field(pdf:, label:, date:, baseline:, text:, signed:) # rubocop:disable Metrics/ParameterLists
      if signed
        pdf.draw_text "#{label}: #{NBSP}#{_fmt_date(date, text:)}", at: [SIGNOFF_GAP, baseline]
      else
        _blank_field(pdf:, label: "#{label}:", x: SIGNOFF_GAP, baseline:, line_end: pdf.bounds.width)
      end
    end

    # The name in a script font, sitting on the signature line. Shrinks if the name is too long for the line.
    def _draw_signature(pdf:, name:, x:, baseline:) # rubocop:disable Naming/MethodParameterName
      max_width = SIGNOFF_GAP - 40 - x - 8
      pdf.font(SIGNATURE_FONT_FAMILY) do
        size = SIGNATURE_FONT_SIZE
        text_width = pdf.width_of(name, size:)
        size = (size * max_width / text_width).floor if text_width > max_width
        pdf.draw_text name, at: [x + 4, baseline + 1], size:
      end
    end

    # A label followed by a ruled line to write on. Returns where the line starts.
    def _blank_field(pdf:, label:, x:, baseline:, line_end:) # rubocop:disable Naming/MethodParameterName
      pdf.draw_text label, at: [x, baseline]
      line_start = x + pdf.width_of(label) + 6
      pdf.mask(:line_width, :stroke_color) do
        pdf.line_width = 0.75
        pdf.stroke_color '000000'
        pdf.stroke_horizontal_line(line_start, line_end, at: baseline - 2)
      end
      line_start
    end

    def _fmt_date(date, text:)
      date&.strftime('%d %B %Y') || text[:unavailable_value]
    end

    def _purchase_request_data(purchase_request, token:) # rubocop:disable Metrics/MethodLength
      detail = purchase_request.purchase_request_detail
      text = {
        title: 'Purchase Request',
        token_label: 'OMIS generated token',
        item_headers: ['Item No', 'Item', 'Description', 'Budget Line', 'Unit Price', 'Total (MWK)'],
        total_label: 'Total',
        charge_labels: { 'levy.rate' => 'Levy', 'vat.rate' => 'VAT' },
        signature_label: 'Signature',
        unavailable_value: '--'
      }

      {
        text:,
        info: [
          ['Purchase Request No', purchase_request.requisition_id.to_s],
          [text[:token_label], token],
          ['Department', detail.department&.department_name],
          ['Purpose of Purchase', purchase_request.purpose],
          ['Donor', donor_name(purchase_request)],
          ['Project', project_name(purchase_request)]
        ],
        items: request_items(purchase_request),
        summary_rows: tax_summary_rows(text:),
        signoffs: [
          ['Requested By', employee_name(purchase_request.initiator), 'Date Requested', purchase_request.initiated_on],
          ['Approved By', employee_name(purchase_request.approver), 'Date Approved', purchase_request.approved_on]
        ]
      }
    end

    def request_items(purchase_request)
      purchase_request.requisition_items.map.with_index(1) do |item, number|
        {
          number:,
          name: item.item_name,
          description: item.item_description,
          budget_line: budget_line_name(item)
        }
      end
    end

    # One row per tax, e.g. "Levy (1%)", "VAT (17.5%)". The rates come from the global properties.
    def tax_summary_rows(text:)
      TAX_CHARGES.map do |name|
        rate = GlobalProperty.find_by(property: name)&.property_value&.to_d
        charge_label(name:, rate:, text:)
      end
    end

    def charge_label(name:, rate:, text:)
      label = text[:charge_labels].fetch(name)
      rate ? "#{label} (#{percent(rate)}%)" : label
    end

    # 0.175 -> "17.5", 0.01 -> "1"
    def percent(rate)
      format('%g', (rate * 100).round(2))
    end

    def budget_line_name(item)
      item.requisition_budget_line&.budget_line&.budget_line_ref
    end

    def donor_name(purchase_request)
      donor = purchase_request.requisition_donor&.donor
      donor&.short_name.presence || donor&.name
    end

    def project_name(purchase_request)
      purchase_request.project&.short_name.presence || purchase_request.project&.project_name
    end

    def employee_name(employee)
      employee&.person&.full_name
    end
  end
end