"! Invoices. Each one bills one delivery whose goods have left, once.
"!
"! This is where revenue appears: the customer owes the full amount, part of
"! it is a sale and the rest is tax that belongs to the state.
CLASS zcl_erp_billing DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES ty_vbrp TYPE STANDARD TABLE OF zvbrp WITH DEFAULT KEY.

    CLASS-METHODS create
      IMPORTING iv_delivery     TYPE zvbrk-vgbel
                iv_date         TYPE zvbrk-fkdat OPTIONAL
      RETURNING VALUE(rv_vbeln) TYPE zvbrk-vbeln
      RAISING   zcx_erp.
    CLASS-METHODS header
      IMPORTING iv_vbeln       TYPE zvbrk-vbeln
      RETURNING VALUE(rs_vbrk) TYPE zvbrk
      RAISING   zcx_erp.
  PRIVATE SECTION.
    CLASS-METHODS check_billable
      IMPORTING is_likp TYPE zlikp
      RAISING   zcx_erp.
    CLASS-METHODS price_items
      IMPORTING is_likp        TYPE zlikp
      RETURNING VALUE(rt_vbrp) TYPE ty_vbrp
      RAISING   zcx_erp.
    CLASS-METHODS post
      IMPORTING is_vbrk         TYPE zvbrk
      RETURNING VALUE(rv_belnr) TYPE zbkpf-belnr
      RAISING   zcx_erp.
ENDCLASS.

CLASS zcl_erp_billing IMPLEMENTATION.
  METHOD create.
    DATA ls_likp TYPE zlikp.
    DATA ls_vbrk TYPE zvbrk.
    DATA lt_vbrp TYPE ty_vbrp.
    DATA ls_vbrp TYPE zvbrp.

    ls_likp = zcl_erp_delivery=>header( iv_delivery ).
    check_billable( ls_likp ).

    ls_vbrk-mandt = sy-mandt.
    ls_vbrk-vgbel = iv_delivery.
    ls_vbrk-aubel = ls_likp-vgbel.
    ls_vbrk-kunrg = ls_likp-kunnr.
    ls_vbrk-waers = zcl_erp_master=>currency( ).
    ls_vbrk-fkdat = iv_date.
    IF ls_vbrk-fkdat IS INITIAL.
      ls_vbrk-fkdat = zcl_erp_master=>today( ).
    ENDIF.
    lt_vbrp = price_items( ls_likp ).
    LOOP AT lt_vbrp INTO ls_vbrp.
      ls_vbrk-netwr = ls_vbrk-netwr + ls_vbrp-netwr.
      ls_vbrk-mwsbk = ls_vbrk-mwsbk + ls_vbrp-mwsbp.
    ENDLOOP.

    rv_vbeln = zcl_erp_number=>next( zcl_erp_number=>c_range-billing ).
    ls_vbrk-vbeln = rv_vbeln.
    ls_vbrk-belnr = post( ls_vbrk ).
    zcl_erp_store=>insert_row( iv_table = 'ZVBRK' is_row = ls_vbrk ).
    LOOP AT lt_vbrp INTO ls_vbrp.
      ls_vbrp-vbeln = rv_vbeln.
      zcl_erp_store=>insert_row( iv_table = 'ZVBRP' is_row = ls_vbrp ).
    ENDLOOP.
  ENDMETHOD.

  METHOD check_billable.
    DATA lv_invoice TYPE zvbrk-vbeln.

    IF is_likp-wbstk <> zcl_erp_delivery=>c_status-issued.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NOT_ISSUED'
          iv_text = |The goods of delivery { is_likp-vbeln } have not left yet|.
    ENDIF.
    SELECT SINGLE vbeln FROM zvbrk INTO lv_invoice
      WHERE mandt = sy-mandt AND vgbel = is_likp-vbeln.
    IF sy-subrc = 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'ALREADY_BILLED'
          iv_text = |Delivery { is_likp-vbeln } was billed by invoice { lv_invoice }|.
    ENDIF.
  ENDMETHOD.

  METHOD price_items.
* The order promised a price and a tax rate. The invoice keeps to them,
* whatever the price list says today.
    DATA lt_vbap  TYPE zcl_erp_order=>ty_vbap.
    DATA ls_vbap  TYPE zvbap.
    DATA lt_lips  TYPE zcl_erp_delivery=>ty_lips.
    DATA ls_lips  TYPE zlips.
    DATA ls_vbrp  TYPE zvbrp.
    DATA lv_posnr TYPE i.

    lt_vbap = zcl_erp_order=>items( is_likp-vgbel ).
    lt_lips = zcl_erp_delivery=>items( is_likp-vbeln ).
    LOOP AT lt_lips INTO ls_lips.
      READ TABLE lt_vbap INTO ls_vbap WITH KEY posnr = ls_lips-vgpos.
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE zcx_erp
          EXPORTING
            iv_code = 'NO_ORDER_ITEM'
            iv_text = |Sales order { is_likp-vgbel } has no item { ls_lips-vgpos }|.
      ENDIF.
      lv_posnr = lv_posnr + 10.
      CLEAR ls_vbrp.
      ls_vbrp-mandt = sy-mandt.
      ls_vbrp-posnr = lv_posnr.
      ls_vbrp-vgpos = ls_lips-posnr.
      ls_vbrp-matnr = ls_lips-matnr.
      ls_vbrp-fkimg = ls_lips-lfimg.
      ls_vbrp-netwr = ls_vbap-netpr * ls_lips-lfimg.
      ls_vbrp-mwsbp = zcl_erp_money=>percent_of( iv_amount = ls_vbrp-netwr
                                                 iv_rate   = ls_vbap-kbetr ).
      APPEND ls_vbrp TO rt_vbrp.
    ENDLOOP.
  ENDMETHOD.

  METHOD post.
    DATA ls_header TYPE zcl_erp_journal=>ty_header.
    DATA lt_items  TYPE zcl_erp_journal=>ty_items.
    DATA ls_item   TYPE zcl_erp_journal=>ty_item.

    ls_header-blart = zcl_erp_journal=>c_type-invoice.
    ls_header-budat = is_vbrk-fkdat.
    ls_header-awtyp = 'INVOICE'.
    ls_header-awkey = is_vbrk-vbeln.
    ls_header-bktxt = |Invoice { is_vbrk-vbeln }|.

    ls_item-saknr = zcl_erp_master=>account_for( 'RECV' ).
    ls_item-shkzg = zcl_erp_journal=>c_side-debit.
    ls_item-dmbtr = is_vbrk-netwr + is_vbrk-mwsbk.
    ls_item-kunnr = is_vbrk-kunrg.
    APPEND ls_item TO lt_items.
    CLEAR ls_item.
    ls_item-saknr = zcl_erp_master=>account_for( 'SALES' ).
    ls_item-shkzg = zcl_erp_journal=>c_side-credit.
    ls_item-dmbtr = is_vbrk-netwr.
    APPEND ls_item TO lt_items.
* a tax rate of zero leaves nothing to post
    IF is_vbrk-mwsbk > 0.
      ls_item-saknr = zcl_erp_master=>account_for( 'TAX' ).
      ls_item-dmbtr = is_vbrk-mwsbk.
      APPEND ls_item TO lt_items.
    ENDIF.
    rv_belnr = zcl_erp_journal=>post( is_header = ls_header it_items = lt_items ).
  ENDMETHOD.

  METHOD header.
    SELECT SINGLE * FROM zvbrk INTO rs_vbrk
      WHERE mandt = sy-mandt AND vbeln = iv_vbeln.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NO_INVOICE'
          iv_text = |There is no invoice "{ iv_vbeln }"|.
    ENDIF.
  ENDMETHOD.
ENDCLASS.
