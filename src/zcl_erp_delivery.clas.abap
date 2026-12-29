"! Deliveries: which units leave the store for an order.
"!
"! Two steps, because two things happen. Creating the delivery sets units
"! aside and is a plan. Posting its goods issue is the moment the units
"! leave: stock goes down, and their cost moves from inventory to cost of
"! goods sold.
CLASS zcl_erp_delivery DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CONSTANTS: BEGIN OF c_status,
                 planned TYPE zlikp-wbstk VALUE 'A',
                 issued  TYPE zlikp-wbstk VALUE 'C',
               END OF c_status.

    TYPES: BEGIN OF ty_item,
             vgpos TYPE zlips-vgpos,
             lfimg TYPE zlips-lfimg,
           END OF ty_item.
    TYPES ty_items TYPE STANDARD TABLE OF ty_item WITH DEFAULT KEY.
    TYPES ty_lips TYPE STANDARD TABLE OF zlips WITH DEFAULT KEY.

    "! Without items the delivery takes everything the order still waits for,
    "! or with iv_partial as much of it as is in stock.
    CLASS-METHODS create
      IMPORTING iv_order        TYPE zlikp-vgbel
                iv_date         TYPE zlikp-lfdat OPTIONAL
                it_items        TYPE ty_items OPTIONAL
                iv_partial      TYPE abap_bool OPTIONAL
      RETURNING VALUE(rv_vbeln) TYPE zlikp-vbeln
      RAISING   zcx_erp.
    CLASS-METHODS post_goods_issue
      IMPORTING iv_vbeln        TYPE zlikp-vbeln
                iv_date         TYPE zlikp-wadat OPTIONAL
      RETURNING VALUE(rv_belnr) TYPE zbkpf-belnr
      RAISING   zcx_erp.
    CLASS-METHODS header
      IMPORTING iv_vbeln       TYPE zlikp-vbeln
      RETURNING VALUE(rs_likp) TYPE zlikp
      RAISING   zcx_erp.
    CLASS-METHODS items
      IMPORTING iv_vbeln       TYPE zlikp-vbeln
      RETURNING VALUE(rt_lips) TYPE ty_lips.

    "! Units of an order item that are on no delivery yet.
    CLASS-METHODS open_quantity
      IMPORTING is_vbap            TYPE zvbap
      RETURNING VALUE(rv_quantity) TYPE i.

    "! Units in stock that no planned delivery has set aside.
    CLASS-METHODS available
      IMPORTING iv_matnr           TYPE zlips-matnr
      RETURNING VALUE(rv_quantity) TYPE i.
  PRIVATE SECTION.
    CLASS-METHODS everything_open
      IMPORTING it_vbap         TYPE zcl_erp_order=>ty_vbap
      RETURNING VALUE(rt_items) TYPE ty_items.
    "! Cuts the items to what is available. If that is nothing, they stay as
    "! they are, and the check that follows says what is missing.
    CLASS-METHODS cut_to_stock
      IMPORTING it_vbap         TYPE zcl_erp_order=>ty_vbap
                it_items        TYPE ty_items
      RETURNING VALUE(rt_items) TYPE ty_items.
    CLASS-METHODS check_available
      IMPORTING it_lips TYPE ty_lips
      RAISING   zcx_erp.
ENDCLASS.

CLASS zcl_erp_delivery IMPLEMENTATION.
  METHOD create.
    DATA ls_vbak  TYPE zvbak.
    DATA lt_vbap  TYPE zcl_erp_order=>ty_vbap.
    DATA ls_vbap  TYPE zvbap.
    DATA lt_items TYPE ty_items.
    DATA ls_item  TYPE ty_item.
    DATA ls_likp  TYPE zlikp.
    DATA lt_lips  TYPE ty_lips.
    DATA ls_lips  TYPE zlips.
    DATA lv_open  TYPE i.
    DATA lv_posnr TYPE i.

    ls_vbak = zcl_erp_order=>header( iv_order ).
    lt_vbap = zcl_erp_order=>items( iv_order ).
    lt_items = it_items.
    IF lt_items IS INITIAL.
      lt_items = everything_open( lt_vbap ).
      IF iv_partial = abap_true.
        lt_items = cut_to_stock( it_vbap = lt_vbap it_items = lt_items ).
      ENDIF.
    ENDIF.
    IF lt_items IS INITIAL.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NOTHING_TO_DELIVER'
          iv_text = |Sales order { iv_order } is delivered in full|.
    ENDIF.

    LOOP AT lt_items INTO ls_item.
      READ TABLE lt_lips TRANSPORTING NO FIELDS WITH KEY vgpos = ls_item-vgpos.
      IF sy-subrc = 0.
        RAISE EXCEPTION TYPE zcx_erp
          EXPORTING
            iv_code = 'ITEM_TWICE'
            iv_text = |Order item { ls_item-vgpos } is on this delivery twice|.
      ENDIF.
      READ TABLE lt_vbap INTO ls_vbap WITH KEY posnr = ls_item-vgpos.
      IF sy-subrc <> 0.
        RAISE EXCEPTION TYPE zcx_erp
          EXPORTING
            iv_code = 'NO_ORDER_ITEM'
            iv_text = |Sales order { iv_order } has no item { ls_item-vgpos }|.
      ENDIF.
      IF ls_item-lfimg <= 0.
        RAISE EXCEPTION TYPE zcx_erp
          EXPORTING
            iv_code = 'BAD_QUANTITY'
            iv_text = 'The quantity must be more than zero'.
      ENDIF.
      lv_open = open_quantity( ls_vbap ).
      IF ls_item-lfimg > lv_open.
        RAISE EXCEPTION TYPE zcx_erp
          EXPORTING
            iv_code = 'MORE_THAN_ORDERED'
            iv_text = |{ ls_vbap-matnr }: { ls_item-lfimg } wanted, { lv_open } still open on the order|.
      ENDIF.
      lv_posnr = lv_posnr + 10.
      CLEAR ls_lips.
      ls_lips-mandt = sy-mandt.
      ls_lips-posnr = lv_posnr.
      ls_lips-vgpos = ls_item-vgpos.
      ls_lips-matnr = ls_vbap-matnr.
      ls_lips-lfimg = ls_item-lfimg.
      APPEND ls_lips TO lt_lips.
    ENDLOOP.
    check_available( lt_lips ).

    rv_vbeln = zcl_erp_number=>next( zcl_erp_number=>c_range-delivery ).
    ls_likp-mandt = sy-mandt.
    ls_likp-vbeln = rv_vbeln.
    ls_likp-vgbel = iv_order.
    ls_likp-kunnr = ls_vbak-kunnr.
    ls_likp-lfdat = iv_date.
    IF ls_likp-lfdat IS INITIAL.
      ls_likp-lfdat = zcl_erp_master=>today( ).
    ENDIF.
    ls_likp-wbstk = c_status-planned.
    zcl_erp_store=>insert_row( iv_table = 'ZLIKP' is_row = ls_likp ).
    LOOP AT lt_lips INTO ls_lips.
      ls_lips-vbeln = rv_vbeln.
      zcl_erp_store=>insert_row( iv_table = 'ZLIPS' is_row = ls_lips ).
    ENDLOOP.
  ENDMETHOD.

  METHOD everything_open.
    DATA ls_vbap TYPE zvbap.
    DATA ls_item TYPE ty_item.

    LOOP AT it_vbap INTO ls_vbap.
      ls_item-vgpos = ls_vbap-posnr.
      ls_item-lfimg = open_quantity( ls_vbap ).
      IF ls_item-lfimg > 0.
        APPEND ls_item TO rt_items.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD cut_to_stock.
    TYPES: BEGIN OF ty_left,
             matnr TYPE zlips-matnr,
             left  TYPE i,
           END OF ty_left.
    DATA lt_left TYPE STANDARD TABLE OF ty_left WITH DEFAULT KEY.
    DATA ls_left TYPE ty_left.
    DATA ls_item TYPE ty_item.
    DATA ls_vbap TYPE zvbap.
    FIELD-SYMBOLS <ls_left> TYPE ty_left.

    LOOP AT it_items INTO ls_item.
      READ TABLE it_vbap INTO ls_vbap WITH KEY posnr = ls_item-vgpos.
      READ TABLE lt_left ASSIGNING <ls_left> WITH KEY matnr = ls_vbap-matnr.
      IF sy-subrc <> 0.
        ls_left-matnr = ls_vbap-matnr.
        ls_left-left = available( ls_vbap-matnr ).
        APPEND ls_left TO lt_left ASSIGNING <ls_left>.
      ENDIF.
      IF ls_item-lfimg > <ls_left>-left.
        ls_item-lfimg = <ls_left>-left.
      ENDIF.
      <ls_left>-left = <ls_left>-left - ls_item-lfimg.
      IF ls_item-lfimg > 0.
        APPEND ls_item TO rt_items.
      ENDIF.
    ENDLOOP.
    IF rt_items IS INITIAL.
      rt_items = it_items.
    ENDIF.
  ENDMETHOD.

  METHOD open_quantity.
    DATA lt_lips TYPE ty_lips.
    DATA ls_lips TYPE zlips.
    DATA lt_likp TYPE STANDARD TABLE OF zlikp WITH DEFAULT KEY.
    DATA ls_likp TYPE zlikp.

    rv_quantity = is_vbap-kwmeng.
    SELECT * FROM zlikp INTO TABLE lt_likp
      WHERE mandt = sy-mandt AND vgbel = is_vbap-vbeln.
    LOOP AT lt_likp INTO ls_likp.
      lt_lips = items( ls_likp-vbeln ).
      LOOP AT lt_lips INTO ls_lips WHERE vgpos = is_vbap-posnr.
        rv_quantity = rv_quantity - ls_lips-lfimg.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD available.
    DATA lt_likp TYPE STANDARD TABLE OF zlikp WITH DEFAULT KEY.
    DATA ls_likp TYPE zlikp.
    DATA lt_lips TYPE ty_lips.
    DATA ls_lips TYPE zlips.

    rv_quantity = zcl_erp_stock=>quantity( iv_matnr ).
    SELECT * FROM zlikp INTO TABLE lt_likp
      WHERE mandt = sy-mandt AND wbstk = c_status-planned.
    LOOP AT lt_likp INTO ls_likp.
      lt_lips = items( ls_likp-vbeln ).
      LOOP AT lt_lips INTO ls_lips WHERE matnr = iv_matnr.
        rv_quantity = rv_quantity - ls_lips-lfimg.
      ENDLOOP.
    ENDLOOP.
  ENDMETHOD.

  METHOD check_available.
* one material can be on several items, so the wanted units are added up
    DATA ls_lips      TYPE zlips.
    DATA ls_same      TYPE zlips.
    DATA lv_wanted    TYPE i.
    DATA lv_available TYPE i.

    LOOP AT it_lips INTO ls_lips.
      CLEAR lv_wanted.
      LOOP AT it_lips INTO ls_same WHERE matnr = ls_lips-matnr.
        lv_wanted = lv_wanted + ls_same-lfimg.
      ENDLOOP.
      lv_available = available( ls_lips-matnr ).
      IF lv_wanted > lv_available.
        RAISE EXCEPTION TYPE zcx_erp
          EXPORTING
            iv_code = 'NOT_ENOUGH_STOCK'
            iv_text = |{ ls_lips-matnr }: { lv_wanted } wanted, { lv_available } available|.
      ENDIF.
    ENDLOOP.
  ENDMETHOD.

  METHOD post_goods_issue.
    DATA ls_before   TYPE zlikp.
    DATA ls_after    TYPE zlikp.
    DATA lt_lips     TYPE ty_lips.
    DATA ls_lips     TYPE zlips.
    DATA ls_movement TYPE zcl_erp_stock=>ty_movement.
    DATA ls_header   TYPE zcl_erp_journal=>ty_header.
    DATA lt_items    TYPE zcl_erp_journal=>ty_items.
    DATA ls_item     TYPE zcl_erp_journal=>ty_item.
    DATA lv_cost     TYPE zbseg-dmbtr.
    DATA lv_line     TYPE i.

    ls_before = header( iv_vbeln ).
    IF ls_before-wbstk = c_status-issued.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'ALREADY_ISSUED'
          iv_text = |The goods of delivery { iv_vbeln } have left already|.
    ENDIF.
    ls_after = ls_before.
    ls_after-wbstk = c_status-issued.
    ls_after-wadat = iv_date.
    IF ls_after-wadat IS INITIAL.
      ls_after-wadat = zcl_erp_master=>today( ).
    ENDIF.
    ls_after-mblnr = zcl_erp_number=>next( zcl_erp_number=>c_range-matdoc ).

    ls_movement-mblnr = ls_after-mblnr.
    ls_movement-bwart = zcl_erp_stock=>c_movement-goods_issue.
    ls_movement-budat = ls_after-wadat.
    ls_movement-vgbel = iv_vbeln.
    lt_lips = items( iv_vbeln ).
    LOOP AT lt_lips INTO ls_lips.
      lv_line = lv_line + 1.
      ls_movement-zeile = lv_line.
      lv_cost = lv_cost + zcl_erp_stock=>issue( is_movement = ls_movement
                                                iv_matnr    = ls_lips-matnr
                                                iv_quantity = ls_lips-lfimg ).
    ENDLOOP.
    zcl_erp_store=>update_row( iv_table  = 'ZLIKP'
                               is_before = ls_before
                               is_after  = ls_after ).

    ls_header-blart = zcl_erp_journal=>c_type-goods_issue.
    ls_header-budat = ls_after-wadat.
    ls_header-awtyp = 'MATDOC'.
    ls_header-awkey = ls_after-mblnr.
    ls_header-bktxt = |Goods issue for delivery { iv_vbeln }|.
    ls_item-saknr = zcl_erp_master=>account_for( 'COGS' ).
    ls_item-shkzg = zcl_erp_journal=>c_side-debit.
    ls_item-dmbtr = lv_cost.
    APPEND ls_item TO lt_items.
    ls_item-saknr = zcl_erp_master=>account_for( 'STOCK' ).
    ls_item-shkzg = zcl_erp_journal=>c_side-credit.
    APPEND ls_item TO lt_items.
    rv_belnr = zcl_erp_journal=>post( is_header = ls_header it_items = lt_items ).
  ENDMETHOD.

  METHOD header.
    SELECT SINGLE * FROM zlikp INTO rs_likp
      WHERE mandt = sy-mandt AND vbeln = iv_vbeln.
    IF sy-subrc <> 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NO_DELIVERY'
          iv_text = |There is no delivery "{ iv_vbeln }"|.
    ENDIF.
  ENDMETHOD.

  METHOD items.
    SELECT * FROM zlips INTO TABLE rt_lips
      WHERE mandt = sy-mandt AND vbeln = iv_vbeln ORDER BY posnr.
  ENDMETHOD.
ENDCLASS.
