"! Day one: the stock HomeCrew starts with, and who paid for it.
"!
"! It is posted through the same classes as everything else, so the first
"! balance sheet balances for the same reason as the last one.
CLASS zcl_erp_opening DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! Posts the opening balance unless the journal has entries already.
    CLASS-METHODS ensure
      RETURNING VALUE(rv_posted) TYPE abap_bool
      RAISING   zcx_erp.

    "! Deletes every document and starts again at day one.
    CLASS-METHODS start_over
      RAISING zcx_erp.
  PRIVATE SECTION.
    CLASS-METHODS post
      RAISING zcx_erp.
ENDCLASS.

CLASS zcl_erp_opening IMPLEMENTATION.
  METHOD ensure.
    DATA lv_entries TYPE i.

    SELECT COUNT( * ) FROM zbkpf INTO lv_entries WHERE mandt = sy-mandt.
    IF lv_entries = 0.
      post( ).
      rv_posted = abap_true.
    ENDIF.
  ENDMETHOD.

  METHOD start_over.
    DELETE FROM zstep WHERE mandt = sy-mandt.
    DELETE FROM zstepr WHERE mandt = sy-mandt.
    DELETE FROM zvbak WHERE mandt = sy-mandt.
    DELETE FROM zvbap WHERE mandt = sy-mandt.
    DELETE FROM zlikp WHERE mandt = sy-mandt.
    DELETE FROM zlips WHERE mandt = sy-mandt.
    DELETE FROM zvbrk WHERE mandt = sy-mandt.
    DELETE FROM zvbrp WHERE mandt = sy-mandt.
    DELETE FROM zbkpf WHERE mandt = sy-mandt.
    DELETE FROM zbseg WHERE mandt = sy-mandt.
    DELETE FROM zmseg WHERE mandt = sy-mandt.
    DELETE FROM zmard WHERE mandt = sy-mandt.
    DELETE FROM zmbew WHERE mandt = sy-mandt.
    post( ).
  ENDMETHOD.

  METHOD post.
    DATA lt_opening  TYPE STANDARD TABLE OF zopbal WITH DEFAULT KEY.
    DATA ls_opening  TYPE zopbal.
    DATA ls_movement TYPE zcl_erp_stock=>ty_movement.
    DATA ls_header   TYPE zcl_erp_journal=>ty_header.
    DATA lt_items    TYPE zcl_erp_journal=>ty_items.
    DATA ls_item     TYPE zcl_erp_journal=>ty_item.
    DATA lv_total    TYPE zbseg-dmbtr.
    DATA lv_line     TYPE i.

    zcl_erp_step=>begin( ).
    ls_movement-mblnr = zcl_erp_number=>next( zcl_erp_number=>c_range-matdoc ).
    ls_movement-bwart = zcl_erp_stock=>c_movement-opening.
    ls_movement-budat = zcl_erp_master=>today( ).
    SELECT * FROM zopbal INTO TABLE lt_opening
      WHERE mandt = sy-mandt ORDER BY matnr.
    LOOP AT lt_opening INTO ls_opening.
      lv_line = lv_line + 1.
      ls_movement-zeile = lv_line.
      zcl_erp_stock=>receive( is_movement = ls_movement
                              iv_matnr    = ls_opening-matnr
                              iv_quantity = ls_opening-menge
                              iv_value    = ls_opening-dmbtr ).
      lv_total = lv_total + ls_opening-dmbtr.
    ENDLOOP.

    ls_header-blart = zcl_erp_journal=>c_type-opening.
    ls_header-budat = zcl_erp_master=>today( ).
    ls_header-awtyp = 'MATDOC'.
    ls_header-awkey = ls_movement-mblnr.
    ls_header-bktxt = 'Opening balance'.
    ls_item-saknr = zcl_erp_master=>account_for( 'STOCK' ).
    ls_item-shkzg = zcl_erp_journal=>c_side-debit.
    ls_item-dmbtr = lv_total.
    APPEND ls_item TO lt_items.
    ls_item-saknr = zcl_erp_master=>account_for( 'EQUITY' ).
    ls_item-shkzg = zcl_erp_journal=>c_side-credit.
    APPEND ls_item TO lt_items.
    zcl_erp_step=>finish( iv_type     = zcl_erp_step=>c_type-opening
                          iv_document = zcl_erp_journal=>post( is_header = ls_header
                                                               it_items  = lt_items )
                          iv_text     = |Day one: stock worth { lv_total } from the owners| ).
  ENDMETHOD.
ENDCLASS.
