"! Stock: how many units there are, and what they are worth.
"!
"! ZMARD counts units per storage location, ZMBEW holds their total value.
"! The unit cost is value divided by quantity, a moving average, so it is
"! never stored and can never disagree with the two.
"!
"! Every change leaves a row in ZMSEG that says why. The ledger is not
"! touched here: the business step that calls this class posts to both in
"! one unit of work.
CLASS zcl_erp_stock DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CONSTANTS c_main_store TYPE zmard-lgort VALUE '0001'.
    CONSTANTS: BEGIN OF c_movement,
                 goods_issue TYPE zmseg-bwart VALUE '601',
                 opening     TYPE zmseg-bwart VALUE '561',
               END OF c_movement.

    "! The movement a change belongs to: its document, type, date and the
    "! business document that asked for it.
    TYPES: BEGIN OF ty_movement,
             mblnr TYPE zmseg-mblnr,
             zeile TYPE zmseg-zeile,
             bwart TYPE zmseg-bwart,
             budat TYPE zmseg-budat,
             vgbel TYPE zmseg-vgbel,
           END OF ty_movement.

    CLASS-METHODS quantity
      IMPORTING iv_matnr           TYPE zmard-matnr
      RETURNING VALUE(rv_quantity) TYPE i.
    CLASS-METHODS value
      IMPORTING iv_matnr        TYPE zmbew-matnr
      RETURNING VALUE(rv_value) TYPE zmbew-salk3.

    "! Units come in, worth iv_value in total.
    CLASS-METHODS receive
      IMPORTING is_movement TYPE ty_movement
                iv_matnr    TYPE zmard-matnr
                iv_quantity TYPE i
                iv_value    TYPE zmbew-salk3
      RAISING   zcx_erp.

    "! Units go out. Returns what they cost.
    CLASS-METHODS issue
      IMPORTING is_movement    TYPE ty_movement
                iv_matnr       TYPE zmard-matnr
                iv_quantity    TYPE i
      RETURNING VALUE(rv_cost) TYPE zmbew-salk3
      RAISING   zcx_erp.
  PRIVATE SECTION.
    CLASS-METHODS check_quantity
      IMPORTING iv_quantity TYPE i
      RAISING   zcx_erp.
    CLASS-METHODS change
      IMPORTING is_movement TYPE ty_movement
                iv_matnr    TYPE zmard-matnr
                iv_quantity TYPE i
                iv_value    TYPE zmbew-salk3
      RAISING   zcx_erp.
ENDCLASS.

CLASS zcl_erp_stock IMPLEMENTATION.
  METHOD quantity.
    SELECT SINGLE labst FROM zmard INTO rv_quantity
      WHERE mandt = sy-mandt AND matnr = iv_matnr AND lgort = c_main_store.
  ENDMETHOD.

  METHOD value.
    SELECT SINGLE salk3 FROM zmbew INTO rv_value
      WHERE mandt = sy-mandt AND matnr = iv_matnr.
  ENDMETHOD.

  METHOD check_quantity.
    IF iv_quantity <= 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'BAD_QUANTITY'
          iv_text = 'The quantity must be more than zero'.
    ENDIF.
  ENDMETHOD.

  METHOD receive.
    check_quantity( iv_quantity ).
    IF iv_value < 0.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'BAD_VALUE'
          iv_text = 'Stock cannot come in with a negative value'.
    ENDIF.
    zcl_erp_master=>material( iv_matnr ).
    change( is_movement = is_movement
            iv_matnr    = iv_matnr
            iv_quantity = iv_quantity
            iv_value    = iv_value ).
  ENDMETHOD.

  METHOD issue.
    DATA lv_stock TYPE i.
    DATA lv_less  TYPE i.
    DATA lv_minus TYPE zmbew-salk3.

    check_quantity( iv_quantity ).
    zcl_erp_master=>material( iv_matnr ).
    lv_stock = quantity( iv_matnr ).
    IF iv_quantity > lv_stock.
      RAISE EXCEPTION TYPE zcx_erp
        EXPORTING
          iv_code = 'NOT_ENOUGH_STOCK'
          iv_text = |{ iv_matnr }: { iv_quantity } wanted, { lv_stock } in stock|.
    ENDIF.
* the last units take the whole remaining value, so no sen stays behind
    rv_cost = zcl_erp_money=>share_of( iv_amount = value( iv_matnr )
                                       iv_part   = iv_quantity
                                       iv_whole  = lv_stock ).
    lv_less = 0 - iv_quantity.
    lv_minus = 0 - rv_cost.
    change( is_movement = is_movement
            iv_matnr    = iv_matnr
            iv_quantity = lv_less
            iv_value    = lv_minus ).
  ENDMETHOD.

  METHOD change.
    DATA ls_mard_before TYPE zmard.
    DATA ls_mard_after  TYPE zmard.
    DATA ls_mbew_before TYPE zmbew.
    DATA ls_mbew_after  TYPE zmbew.
    DATA ls_mseg        TYPE zmseg.

    MOVE-CORRESPONDING is_movement TO ls_mseg.
    ls_mseg-mandt = sy-mandt.
    ls_mseg-matnr = iv_matnr.
    ls_mseg-lgort = c_main_store.
    ls_mseg-shkzg = 'S'.
    IF iv_quantity < 0.
      ls_mseg-shkzg = 'H'.
    ENDIF.
    ls_mseg-menge = abs( iv_quantity ).
    ls_mseg-waers = zcl_erp_master=>currency( ).
    ls_mseg-dmbtr = abs( iv_value ).
    zcl_erp_store=>insert_row( iv_table = 'ZMSEG' is_row = ls_mseg ).

    SELECT SINGLE * FROM zmard INTO ls_mard_before
      WHERE mandt = sy-mandt AND matnr = iv_matnr AND lgort = c_main_store.
    IF sy-subrc = 0.
      ls_mard_after = ls_mard_before.
      ls_mard_after-labst = ls_mard_after-labst + iv_quantity.
      zcl_erp_store=>update_row( iv_table  = 'ZMARD'
                                 is_before = ls_mard_before
                                 is_after  = ls_mard_after ).
    ELSE.
      ls_mard_after-mandt = sy-mandt.
      ls_mard_after-matnr = iv_matnr.
      ls_mard_after-lgort = c_main_store.
      ls_mard_after-labst = iv_quantity.
      zcl_erp_store=>insert_row( iv_table = 'ZMARD' is_row = ls_mard_after ).
    ENDIF.

    SELECT SINGLE * FROM zmbew INTO ls_mbew_before
      WHERE mandt = sy-mandt AND matnr = iv_matnr.
    IF sy-subrc = 0.
      ls_mbew_after = ls_mbew_before.
      ls_mbew_after-salk3 = ls_mbew_after-salk3 + iv_value.
      zcl_erp_store=>update_row( iv_table  = 'ZMBEW'
                                 is_before = ls_mbew_before
                                 is_after  = ls_mbew_after ).
    ELSE.
      ls_mbew_after-mandt = sy-mandt.
      ls_mbew_after-matnr = iv_matnr.
      ls_mbew_after-waers = ls_mseg-waers.
      ls_mbew_after-salk3 = iv_value.
      zcl_erp_store=>insert_row( iv_table = 'ZMBEW' is_row = ls_mbew_after ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
