"! Sales orders: a promise to deliver, at a price.
"!
"! An order moves no stock and no money. It is not in the ledger, because
"! nothing has happened yet that an accountant would record.
CLASS zcl_erp_order DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    TYPES: BEGIN OF ty_header,
             kunnr TYPE zvbak-kunnr,
             audat TYPE zvbak-audat,
           END OF ty_header.
    TYPES: BEGIN OF ty_item,
             matnr  TYPE zvbap-matnr,
             kwmeng TYPE zvbap-kwmeng,
           END OF ty_item.
    TYPES ty_items TYPE STANDARD TABLE OF ty_item WITH DEFAULT KEY.
    TYPES ty_vbap TYPE STANDARD TABLE OF zvbap WITH DEFAULT KEY.

    "! Prices the items and saves the order. Without a date it is today's.
    CLASS-METHODS create
      IMPORTING is_header       TYPE ty_header
                it_items        TYPE ty_items
      RETURNING VALUE(rv_vbeln) TYPE zvbak-vbeln
      RAISING   zcx_erp.
    CLASS-METHODS header
      IMPORTING iv_vbeln       TYPE zvbak-vbeln
      RETURNING VALUE(rs_vbak) TYPE zvbak
      RAISING   zcx_erp.
    CLASS-METHODS items
      IMPORTING iv_vbeln       TYPE zvbak-vbeln
      RETURNING VALUE(rt_vbap) TYPE ty_vbap.
ENDCLASS.

CLASS zcl_erp_order IMPLEMENTATION.
  METHOD create.
    DATA ls_vbak     TYPE zvbak.
    DATA lt_vbap     TYPE ty_vbap.
    DATA ls_vbap     TYPE zvbap.
    DATA ls_item     TYPE ty_item.
    DATA ls_material TYPE zmara.
    DATA ls_price    TYPE zcl_erp_pricing=>ty_price.
    DATA lv_posnr    TYPE i.

    ls_vbak-mandt = sy-mandt.
    ls_vbak-kunnr = is_header-kunnr.
    ls_vbak-audat = is_header-audat.
    IF ls_vbak-audat IS INITIAL.
      ls_vbak-audat = zcl_erp_master=>today( ).
    ENDIF.
    ls_vbak-waers = zcl_erp_master=>currency( ).
    zcl_erp_master=>customer( ls_vbak-kunnr ).
    IF it_items IS INITIAL.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NO_ITEMS'
          iv_text = 'An order needs at least one item'.
    ENDIF.

    LOOP AT it_items INTO ls_item.
      IF ls_item-kwmeng <= 0.
        RAISE EXCEPTION TYPE zcx_erp
          EXPORTING
            iv_code = 'BAD_QUANTITY'
            iv_text = 'The quantity must be more than zero'.
      ENDIF.
      ls_material = zcl_erp_master=>material( ls_item-matnr ).
      ls_price = zcl_erp_pricing=>price( iv_matnr    = ls_item-matnr
                                         iv_quantity = ls_item-kwmeng
                                         iv_date     = ls_vbak-audat ).
      lv_posnr = lv_posnr + 10.
      CLEAR ls_vbap.
      MOVE-CORRESPONDING ls_price TO ls_vbap.
      ls_vbap-mandt = sy-mandt.
      ls_vbap-posnr = lv_posnr.
      ls_vbap-matnr = ls_item-matnr.
      ls_vbap-kwmeng = ls_item-kwmeng.
      ls_vbap-meins = ls_material-meins.
      APPEND ls_vbap TO lt_vbap.
      ls_vbak-netwr = ls_vbak-netwr + ls_vbap-netwr.
      ls_vbak-mwsbp = ls_vbak-mwsbp + ls_vbap-mwsbp.
    ENDLOOP.

    rv_vbeln = zcl_erp_number=>next( zcl_erp_number=>c_range-order ).
    ls_vbak-vbeln = rv_vbeln.
    zcl_erp_store=>insert_row( iv_table = 'ZVBAK' is_row = ls_vbak ).
    LOOP AT lt_vbap INTO ls_vbap.
      ls_vbap-vbeln = rv_vbeln.
      zcl_erp_store=>insert_row( iv_table = 'ZVBAP' is_row = ls_vbap ).
    ENDLOOP.
  ENDMETHOD.

  METHOD header.
    SELECT SINGLE * FROM zvbak INTO rs_vbak
      WHERE mandt = sy-mandt AND vbeln = iv_vbeln.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NO_ORDER'
          iv_text = |There is no sales order "{ iv_vbeln }"|.
    ENDIF.
  ENDMETHOD.

  METHOD items.
    SELECT * FROM zvbap INTO TABLE rt_vbap
      WHERE mandt = sy-mandt AND vbeln = iv_vbeln ORDER BY posnr.
  ENDMETHOD.
ENDCLASS.
