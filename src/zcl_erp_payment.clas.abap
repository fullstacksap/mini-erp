"! Money that customers send. A payment settles one invoice in full.
"!
"! It has no table of its own. A payment is a journal entry: bank goes up,
"! what the customer owes goes down, and the invoice item is marked as
"! settled by it.
CLASS zcl_erp_payment DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! Returns the journal entry of the payment.
    CLASS-METHODS receive
      IMPORTING iv_invoice      TYPE zvbrk-vbeln
                iv_amount       TYPE zbseg-dmbtr OPTIONAL
                iv_date         TYPE zbkpf-budat OPTIONAL
      RETURNING VALUE(rv_belnr) TYPE zbkpf-belnr
      RAISING   zcx_erp.

    "! What is still to be paid on an invoice.
    CLASS-METHODS open_amount
      IMPORTING iv_invoice       TYPE zvbrk-vbeln
      RETURNING VALUE(rv_amount) TYPE zbseg-dmbtr
      RAISING   zcx_erp.
ENDCLASS.

CLASS zcl_erp_payment IMPLEMENTATION.
  METHOD receive.
    DATA ls_vbrk   TYPE zvbrk.
    DATA lv_open   TYPE zbseg-dmbtr.
    DATA ls_header TYPE zcl_erp_journal=>ty_header.
    DATA lt_items  TYPE zcl_erp_journal=>ty_items.
    DATA ls_item   TYPE zcl_erp_journal=>ty_item.

    ls_vbrk = zcl_erp_billing=>header( iv_invoice ).
    lv_open = open_amount( iv_invoice ).
    IF lv_open = 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'ALREADY_PAID'
          iv_text = |Invoice { iv_invoice } is paid already|.
    ENDIF.
    IF iv_amount IS SUPPLIED AND iv_amount <> lv_open.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'WRONG_AMOUNT'
          iv_text = |Invoice { iv_invoice } is open with { lv_open }, not { iv_amount }|.
    ENDIF.

    ls_header-blart = zcl_erp_journal=>c_type-payment.
    ls_header-budat = iv_date.
    IF ls_header-budat IS INITIAL.
      ls_header-budat = zcl_erp_master=>today( ).
    ENDIF.
    ls_header-awtyp = 'PAYMENT'.
    ls_header-awkey = iv_invoice.
    ls_header-bktxt = |Payment of invoice { iv_invoice }|.
    ls_item-saknr = zcl_erp_master=>account_for( 'BANK' ).
    ls_item-shkzg = zcl_erp_journal=>c_side-debit.
    ls_item-dmbtr = lv_open.
    APPEND ls_item TO lt_items.
    ls_item-saknr = zcl_erp_master=>account_for( 'RECV' ).
    ls_item-shkzg = zcl_erp_journal=>c_side-credit.
    ls_item-kunnr = ls_vbrk-kunrg.
    APPEND ls_item TO lt_items.
    rv_belnr = zcl_erp_journal=>post( is_header = ls_header it_items = lt_items ).

* both sides are settled now: what was owed, and the money that paid it
    zcl_erp_journal=>clear_item( iv_belnr    = ls_vbrk-belnr
                                 iv_clearing = rv_belnr
                                 iv_date     = ls_header-budat ).
    zcl_erp_journal=>clear_item( iv_belnr    = rv_belnr
                                 iv_clearing = rv_belnr
                                 iv_date     = ls_header-budat ).
  ENDMETHOD.

  METHOD open_amount.
    DATA ls_vbrk TYPE zvbrk.
    DATA ls_bseg TYPE zbseg.

    ls_vbrk = zcl_erp_billing=>header( iv_invoice ).
    SELECT SINGLE * FROM zbseg INTO ls_bseg
      WHERE mandt = sy-mandt AND belnr = ls_vbrk-belnr AND kunnr = ls_vbrk-kunrg.
    IF sy-subrc = 0 AND ls_bseg-augbl IS INITIAL.
      rv_amount = ls_bseg-dmbtr.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
