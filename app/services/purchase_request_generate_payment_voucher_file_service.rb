# frozen_string_literal: true

# Generates a payment voucher file for a purchase request
class PurchaseRequestGeneratePaymentVoucherFileService # rubocop:disable Metrics/ClassLength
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

  # Item No, Description, Unit Price, Quantity, Amount. Adds up to the page width (595 - 2 * 40 margin = 515).
  ITEM_COLUMN_WIDTHS = [38, 215, 80, 60, 122].freeze

  # These charges are listed first, in this order, under the items. Any other charge follows alphabetically.
  CHARGE_ORDER = %w[levy.rate vat.rate].freeze

  ONES = %w[zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen
            fifteen sixteen seventeen eighteen nineteen].freeze
  TENS = %w[_ _ twenty thirty forty fifty sixty seventy eighty ninety].freeze
  SCALES = [[1_000_000_000, 'billion'], [1_000_000, 'million'], [1_000, 'thousand']].freeze

  class << self
    def generate_signed_payment_voucher(purchase_request:, supplier_fulfillment:, document_number:, output_path:)
      _build_payment_voucher(purchase_request:, supplier_fulfillment:, document_number:, output_path:, signed: true)
    end

    # Same document without the stamp, with signature lines and blank date lines to fill in by hand.
    def generate_unsigned_payment_voucher(purchase_request:, supplier_fulfillment:, document_number:, output_path:)
      _build_payment_voucher(purchase_request:, supplier_fulfillment:, document_number:, output_path:, signed: false)
    end

    private

    def _build_payment_voucher(purchase_request:, supplier_fulfillment:, document_number:, output_path:, signed:) # rubocop:disable Metrics/AbcSize,Metrics/MethodLength
      data = _payment_voucher_data(purchase_request, supplier_fulfillment, document_number:)
      text = data[:text]

      Prawn::Document.generate(output_path, page_size: 'A4', page_layout: :portrait,
                                            left_margin: 40, right_margin: 40) do |pdf|
        pdf.image LETTERHEAD, width: pdf.bounds.width
        pdf.move_down 20
        # kerning: false keeps the 18pt title out of Prawn's width cache, which would otherwise make the same
        # words ("Payment", "Voucher") look too wide in the 10pt info table labels and truncate them.
        pdf.text text[:title], size: 18, style: :bold, align: :center, kerning: false
        pdf.move_down 20

        _add_info_table(pdf:, rows: data[:info])
        _add_terms(pdf:, text:)
        _add_items_table(pdf:, items: data[:items], summary_rows: data[:summary_rows], total: data[:total], text:)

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

    # Thin rule to set the terms apart from the voucher details, text slightly smaller than the body.
    def _add_terms(pdf:, text:) # rubocop:disable Metrics/MethodLength
      pdf.move_down 20
      pdf.mask(:line_width, :stroke_color) do
        pdf.line_width = 0.5
        pdf.stroke_color '999999'
        pdf.stroke_horizontal_rule
      end
      pdf.move_down 8
      pdf.text text[:terms], align: :justify, size: 9
      pdf.move_down 5
      pdf.text text[:payment_note], inline_format: true, size: 9
      pdf.move_down 15
    end

    # The items, then one row per charge (levy, VAT, ...) and the total, all in the same table.
    def _add_items_table(pdf:, items:, summary_rows:, total:, text:) # rubocop:disable Metrics/MethodLength
      pdf.move_down 20
      ensure_space(pdf:, required_height: 120)
      pdf.move_down 8

      table_data = _items_table_data(items, summary_rows, total, text)
      pdf.table(table_data, column_widths: ITEM_COLUMN_WIDTHS, header: true, cell_style: { size: 9 }) do
        row(0).font_style = :bold
        row(0).background_color = 'EEEEEE'
        columns(2..4).align = :right
      end

      pdf.move_down 12
      pdf.text "<b>#{text[:amount_in_words_label]}:</b> #{_amount_in_words(total, text:)}",
               inline_format: true, size: 9
      pdf.move_down 25
    end

    def _items_table_data(items, summary_rows, total, text)
      item_rows = items.map do |item|
        [
          item[:number].to_s,
          item[:description].to_s,
          _money(item[:unit_price]),
          item[:quantity].to_s,
          _money(item[:amount])
        ]
      end

      [text[:item_headers]] + item_rows + _summary_table_rows(summary_rows, total, text)
    end

    # The label spans every column except the last so it sits right-aligned next to the amount.
    # The summary rows (charges and total) have no borders, so they read as a block under the items grid.
    #   Levy (1%)      1,000.00
    #   VAT (17.5%)   17,500.00
    #   Total        118,500.00
    def _summary_table_rows(summary_rows, total, text) # rubocop:disable Metrics/MethodLength
      label_span = text[:item_headers].size - 1

      rows = summary_rows.map do |label, amount|
        [
          { content: label, colspan: label_span, align: :right, borders: [] },
          { content: _money(amount), borders: [] }
        ]
      end

      rows << [
        { content: text[:total_label], colspan: label_span, align: :right, font_style: :bold,
          background_color: 'EEEEEE', borders: [] },
        { content: _money(total), font_style: :bold, background_color: 'EEEEEE', borders: [] }
      ]
    end

    def _add_signoff_section(pdf:, signoffs:, text:, signed:) # rubocop:disable Metrics/AbcSize,Metrics/MethodLength
      pdf.move_down 20
      pdf.font_families.update(SIGNATURE_FONT_FAMILY => { normal: SIGNATURE_FONT_FILE }) if signed

      signoffs.each do |label, name, date_label, date|
        ensure_space(pdf:, required_height: 52)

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

    def _money(amount)
      ActiveSupport::NumberHelper.number_to_currency(amount || 0, unit: '', precision: 2)
    end

    def _fmt_date(date, text:)
      date&.strftime('%d %B %Y') || text[:unavailable_value]
    end

    # 312000.0 -> "Three hundred and twelve thousand Malawi Kwacha only"
    def _amount_in_words(amount, text:)
      kwacha, tambala = (amount.to_d * 100).round.to_i.divmod(100)
      amount_text = "#{_number_to_words(kwacha)} #{text[:currency_name]}"
      amount_text += " #{text[:conjunction]} #{_number_to_words(tambala)} #{text[:subunit_name]}" if tambala.positive?
      "#{amount_text} #{text[:only_label]}".sub(/\A./, &:upcase)
    end

    def _number_to_words(number) # rubocop:disable Metrics/MethodLength
      return ONES[0] if number.zero?

      words = []
      SCALES.each do |value, name|
        next if number < value

        words << "#{_words_below_thousand(number / value)} #{name}"
        number %= value
      end
      if number.positive?
        chunk = _words_below_thousand(number)
        words << (number < 100 && words.any? ? "and #{chunk}" : chunk)
      end
      words.join(' ')
    end

    def _words_below_thousand(number) # rubocop:disable Metrics/AbcSize,Metrics/MethodLength
      parts = []
      if number >= 100
        parts << "#{ONES[number / 100]} hundred"
        number %= 100
        parts << 'and' if number.positive?
      end
      if number >= 20
        parts << ((number % 10).zero? ? TENS[number / 10] : "#{TENS[number / 10]}-#{ONES[number % 10]}")
      elsif number.positive?
        parts << ONES[number]
      end
      parts.join(' ')
    end

    def _payment_voucher_data(purchase_request, supplier_fulfillment, document_number:) # rubocop:disable Metrics/MethodLength,Metrics/AbcSize
      detail = purchase_request.purchase_request_detail
      supplier = supplier_fulfillment.supplier
      items = supplier_items(supplier)
      text = {
        title: 'Payment Voucher',
        terms: 'This is a request for payment to the supplier named above for the item(s) specified below:',
        payment_note: "<b>Note:</b> Payment must be made within #{payment_period_days} days after the item has " \
                      'been delivered.',
        item_headers: ['Item No', 'Description', 'Unit Price', 'Quantity', 'Amount (MWK)'],
        total_label: 'Total',
        charge_labels: {
          'levy.rate' => 'Levy',
          'vat.rate' => 'VAT',
          'dmvic.fee' => 'DMVIC Fee',
          'stamp.duty.fee' => 'Stamp Duty',
          'service.withholding.tax.rate' => 'Service Withholding Tax',
          'supplies.withholding.tax.rate' => 'Supplies Withholding Tax'
        },
        amount_in_words_label: 'Amount in words',
        signature_label: 'Signature',
        unavailable_value: '--',
        currency_name: 'Malawi Kwacha',
        subunit_name: 'Tambala',
        conjunction: 'and',
        only_label: 'only'
      }
      item_charge_rows = charge_summary_rows(items, text:)
      withholding_tax_rows = withholding_tax_summary_rows(supplier, items, text:)

      {
        text:,
        info: [
          ['Payment Voucher No', document_number],
          ['Department', detail.department&.department_name],
          ['Purpose of Purchase', purchase_request.purpose],
          ['Donor', donor_name(purchase_request)],
          ['Project', project_name(purchase_request)],
          ['Supplier Name', supplier.name],
          ['Supplier Mobile', supplier.mobile_number],
          ['Supplier Email', supplier.email]
        ],
        items:,
        summary_rows: item_charge_rows + withholding_tax_rows,
        total: items.sum { |item| item[:amount] } + (item_charge_rows + withholding_tax_rows).sum { |_label, amount| amount },
        signoffs: [
          ['Prepared By', employee_name(supplier_fulfillment.payment_request_preparer), 'Date Prepared',
           supplier_fulfillment.payment_request_prepared_on],
          ['Reviewed By', employee_name(supplier_fulfillment.payment_request_finance_approver), 'Date Reviewed',
           supplier_fulfillment.payment_request_finance_approved_on],
          ['Approved By', employee_name(supplier_fulfillment.payment_request_ed_approver), 'Date Approved',
           supplier_fulfillment.payment_request_ed_approved_on]
        ]
      }
    end

    # Each item carries its own amount (unit price x quantity) and the charges that apply to it.
    # The charges are added up under the items, not shown per item.
    def supplier_items(supplier) # rubocop:disable Metrics/MethodLength,Metrics/AbcSize
      quotations = supplier.requisition_item_quotations.selected.includes(
        requisition_item: { requisition_item_charges: :charge }
      )

      quotations.map.with_index(1) do |quotation, number|
        item = quotation.requisition_item
        amount = item.quantity.to_d * quotation.unit_price

        {
          number:,
          description: item.item_description.presence || item.item_name,
          unit_price: quotation.unit_price,
          quantity: item.quantity,
          amount:,
          charges: item.requisition_item_charges.map { |item_charge| charge_line(item_charge, amount) }
        }
      end
    end

    # rate is only set for percentage charges, so a fee never gets a "(x%)" in its label
    def charge_line(item_charge, amount)
      {
        name: item_charge.charge.name,
        rate: item_charge.charge.rate? ? item_charge.charge_value : nil,
        amount: charge_amount(item_charge, amount)
      }
    end

    def charge_amount(item_charge, subtotal)
      item_charge.charge.rate? ? subtotal * item_charge.charge_value : item_charge.charge_value
    end

    # One [label, amount] row per charge across all items, e.g. ["Levy (1%)", 1000], ["VAT (17.5%)", 17500].
    # Items that carry the charge with a different rate get their own row. Each row is rounded to the cent
    # so the rows printed on the voucher add up to the total.
    def charge_summary_rows(items, text:)
      lines = items.flat_map { |item| item[:charges] }

      lines.group_by { |line| [line[:name], line[:rate]] }
           .sort_by { |(name, _rate), _group| [CHARGE_ORDER.index(name) || CHARGE_ORDER.size, name] }
           .map do |(name, rate), group|
        [charge_label(name:, rate:, text:), group.sum { |line| line[:amount] }.round(2)]
      end
    end

    # Withholding tax belongs to a supplier, not an LPO line item. It is only deducted on the
    # payment voucher from the supplier's quoted subtotal, so it is represented as a negative row.
    def withholding_tax_summary_rows(supplier, items, text:)
      subtotal = items.sum { |item| item[:amount] }

      supplier.requisition_supplier_charges.includes(:charge)
              .filter_map do |supplier_charge|
        charge = supplier_charge.charge
        next unless charge.applies_to_supplier?

        amount = charge.rate? ? subtotal * supplier_charge.charge_value : supplier_charge.charge_value
        label = charge_label(name: charge.name, rate: charge.rate? ? supplier_charge.charge_value : nil, text:)
        ["Less: #{label}", -amount.round(2)]
      end
    end

    def charge_label(name:, rate:, text:)
      label = text[:charge_labels].fetch(name) { name.to_s.humanize }
      rate ? "#{label} (#{percent(rate)}%)" : label
    end

    # 0.175 -> "17.5", 0.01 -> "1"
    def percent(rate)
      format('%g', (rate * 100).round(2))
    end

    def payment_period_days
      GlobalProperty.find_by(property: 'lpo.payment.period.in.days')&.property_value.to_i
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
