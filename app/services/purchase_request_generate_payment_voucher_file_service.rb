# frozen_string_literal: true

# Generates a payment voucher file for a purchase request
class PurchaseRequestGeneratePaymentVoucherFileService # rubocop:disable Metrics/ClassLength
  extend PdfHelper # gives us _write_line, _add_footer, _add_stamp, ensure_space as class methods

  LETTERHEAD = 'app/assets/images/GHII-Letterhead.png'
  NBSP = Prawn::Text::NBSP
  SIGNOFF_GAP = 300
  SIGNATURE_GAP = 30 # space left above the signature line for signing
  TOKEN_LABEL = 'OMIS generated token' # only shown on the signed payment voucher
  STAMP_Y = 160
  STAMP_WIDTH = 180

  ONES = %w[zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen
            fifteen sixteen seventeen eighteen nineteen].freeze
  TENS = %w[_ _ twenty thirty forty fifty sixty seventy eighty ninety].freeze
  SCALES = [[1_000_000_000, 'billion'], [1_000_000, 'million'], [1_000, 'thousand']].freeze

  class << self
    def generate_signed_payment_voucher(purchase_request:, supplier_fulfillment:, token:, output_path:)
      _build_payment_voucher(purchase_request:, supplier_fulfillment:, token:, output_path:, signed: true)
    end

    # Same document without the token and stamp, with signature lines and blank date lines to fill in by hand.
    def generate_unsigned_payment_voucher(purchase_request:, supplier_fulfillment:, output_path:)
      _build_payment_voucher(purchase_request:, supplier_fulfillment:, output_path:, signed: false)
    end

    private

    def _build_payment_voucher(purchase_request:, supplier_fulfillment:, output_path:, signed:, token: nil) # rubocop:disable Metrics/AbcSize,Metrics/MethodLength
      data = _payment_voucher_data(purchase_request, supplier_fulfillment, token:)
      info_rows = signed ? data[:info] : data[:info].reject { |label, _value| label == TOKEN_LABEL }

      Prawn::Document.generate(output_path, page_size: 'A4', page_layout: :portrait,
                                            left_margin: 40, right_margin: 40) do |pdf|
        pdf.image LETTERHEAD, width: pdf.bounds.width
        pdf.move_down 20
        pdf.text 'Payment Voucher', size: 18, style: :bold, align: :center
        pdf.move_down 20

        _add_info_table(pdf:, rows: info_rows)
        _add_terms(pdf:, payment_period_days: data[:payment_period_days])
        _add_items_table(pdf:, items: data[:items], total: data[:total])

        if signed
          _add_signoff_section(pdf:, signoffs: data[:signoffs])
        else
          _add_unsigned_signoff_section(pdf:, signoffs: data[:signoffs])
        end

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

    # Thin rule to set the terms apart from the request details, text slightly smaller than the body.
    def _add_terms(pdf:, payment_period_days:) # rubocop:disable Metrics/MethodLength
      pdf.move_down 20
      pdf.mask(:line_width, :stroke_color) do
        pdf.line_width = 0.5
        pdf.stroke_color '999999'
        pdf.stroke_horizontal_rule
      end
      pdf.move_down 8
      pdf.text 'This is a request for payment to the supplier named above for the item(s) specified below:',
               align: :justify, size: 9
      pdf.move_down 5
      pdf.text "<b>Note:</b> Payment must be made within #{payment_period_days} days after the item has " \
               'been delivered.', inline_format: true, size: 9
      pdf.move_down 20
    end

    def _add_items_table(pdf:, items:, total:) # rubocop:disable Metrics/MethodLength
      pdf.move_down 20
      ensure_space(pdf:, required_height: 120)
      pdf.move_down 8

      pdf.table(_items_table_data(items), column_widths: [38, 125, 72, 55, 65, 65, 95], header: true,
                                         cell_style: { size: 9 }) do
        row(0).font_style = :bold
        row(0).background_color = 'EEEEEE'
        columns(2..6).align = :right
      end

      pdf.move_down 12
      pdf.text "<b>Amount in words:</b> #{_amount_in_words(total)}", inline_format: true, size: 9
      pdf.move_down 30
    end

    def _items_table_data(items)
      [['Item No', 'Description', 'Unit Price', 'Quantity', 'VAT Fee (MWK)', 'Levy Fee (MWK)', 'Total (MWK)']] +
        items.map do |item|
          [
            item[:number].to_s,
            item[:description].to_s,
            _money(item[:unit_price]),
            item[:quantity].to_s,
            _money(item[:vat_fee]),
            _money(item[:levy_fee]),
            _money(item[:total])
          ]
        end
    end

    def _add_signoff_section(pdf:, signoffs:)
      pdf.move_down 20
      signoffs.each do |label, name, date_label, date|
        _write_line(
          pdf:,
          previous_text: "#{label}: #{NBSP}#{name || '--'}",
          next_text: "#{date_label}: #{NBSP}#{_fmt_date(date)}",
          move_down: 15, target_width: SIGNOFF_GAP
        )
      end
    end

    # Names stay; each person gets a blank date line and a signature line to fill in by hand.
    #   Prepared By:  Name              Date Prepared: ____________
    #   Signature: ______________
    def _add_unsigned_signoff_section(pdf:, signoffs:)
      signoffs.each do |label, name, date_label, _date|
        ensure_space(pdf:, required_height: 30) # a block is ~60pt tall but ensure_space already keeps a footer zone free # rubocop:disable Layout/LineLength

        name_baseline = pdf.cursor - pdf.font.ascender
        pdf.draw_text "#{label}: #{NBSP}#{name || '--'}", at: [0, name_baseline]
        _blank_field(pdf:, label: "#{date_label}:", x: SIGNOFF_GAP, baseline: name_baseline,
                     line_end: pdf.bounds.width)

        signature_baseline = name_baseline - SIGNATURE_GAP
        _blank_field(pdf:, label: 'Signature:', x: 0, baseline: signature_baseline, line_end: SIGNOFF_GAP - 40)

        pdf.move_cursor_to signature_baseline - 22
      end
    end

    # A label followed by a ruled line to write on.
    def _blank_field(pdf:, label:, x:, baseline:, line_end:) # rubocop:disable Naming/MethodParameterName
      pdf.draw_text label, at: [x, baseline]
      pdf.mask(:line_width, :stroke_color) do
        pdf.line_width = 0.75
        pdf.stroke_color '000000'
        pdf.stroke_horizontal_line(x + pdf.width_of(label) + 6, line_end, at: baseline - 2)
      end
    end

    def _money(amount)
      ActiveSupport::NumberHelper.number_to_currency(amount || 0, unit: '', precision: 2)
    end

    def _fmt_date(date)
      date&.strftime('%d %B %Y') || '--'
    end

    # 312000.0 -> "Three hundred and twelve thousand Malawi Kwacha only"
    def _amount_in_words(amount)
      kwacha, tambala = (amount.to_d * 100).round.to_i.divmod(100)
      text = "#{_number_to_words(kwacha)} Malawi Kwacha"
      text += " and #{_number_to_words(tambala)} Tambala" if tambala.positive?
      "#{text} only".sub(/\A./, &:upcase)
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

    def _payment_voucher_data(purchase_request, supplier_fulfillment, token:) # rubocop:disable Metrics/MethodLength,Metrics/AbcSize
      detail = purchase_request.purchase_request_detail
      supplier = supplier_fulfillment.supplier
      items = supplier_items(supplier)
      {
        info: [
          ['Payment Voucher No', "#{supplier_fulfillment.id}GHII#{purchase_request.requisition_id}"],
          [TOKEN_LABEL, token],
          ['Department', detail.department&.department_name],
          ['Purpose of Purchase', purchase_request.purpose],
          ['Donor', donor_name(purchase_request)],
          ['Project', project_name(purchase_request)],
          ['Supplier Name', supplier.name],
          ['Supplier Mobile', supplier.mobile_number],
          ['Supplier Email', supplier.email]
        ],
        payment_period_days: payment_period_days,
        items:,
        total: items.sum { |item| item[:total] },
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

    def supplier_items(supplier)
      supplier.requisition_item_quotations.selected.includes(
        requisition_item: { requisition_item_charges: :charge }
      ).each_with_index.map do |quotation, index|
        item = quotation.requisition_item
        subtotal = item.quantity.to_d * quotation.unit_price
        levy_fee = charge_amount(item, subtotal, 'levy.rate')
        vat_fee = charge_amount(item, subtotal, 'vat.rate')
        total = item.requisition_item_charges.reduce(subtotal) do |running_total, item_charge|
          item_charge.charge.rate? ? running_total + (subtotal * item_charge.charge_value) : running_total + item_charge.charge_value
        end

        {
          number: index + 1,
          description: item.item_description,
          unit_price: quotation.unit_price,
          quantity: item.quantity,
          vat_fee:,
          levy_fee:,
          total: total.round(2)
        }
      end
    end

    def charge_amount(item, subtotal, charge_name)
      item_charge = item.requisition_item_charges.find { |record| record.charge.name == charge_name }
      return 0.to_d unless item_charge

      item_charge.charge.rate? ? subtotal * item_charge.charge_value : item_charge.charge_value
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
