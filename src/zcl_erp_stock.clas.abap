"! Stock: how many units there are, and what they are worth.
"!
"! ZMARD counts units per storage location, ZMBEW holds their total value.
"! The unit cost is value divided by quantity, a moving average, so it is
"! never stored and can never disagree with the two.
"!
"! This class moves units and value. It does not post to the ledger: the
"! business step that calls it does both in one unit of work.
CLASS zcl_erp_stock DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    CONSTANTS c_main_store TYPE zmard-lgort VALUE '0001'.
    CONSTANTS c_currency TYPE zmbew-waers VALUE 'MYR'.

    CLASS-METHODS quantity
      IMPORTING iv_matnr           TYPE zmard-matnr
      RETURNING VALUE(rv_quantity) TYPE i.
    CLASS-METHODS value
      IMPORTING iv_matnr        TYPE zmbew-matnr
      RETURNING VALUE(rv_value) TYPE zmbew-salk3.

    "! Units come in, worth iv_value in total.
    CLASS-METHODS receive
      IMPORTING iv_matnr    TYPE zmard-matnr
                iv_quantity TYPE i
                iv_value    TYPE zmbew-salk3
      RAISING   zcx_erp.

    "! Units go out. Returns what they cost.
    CLASS-METHODS issue
      IMPORTING iv_matnr       TYPE zmard-matnr
                iv_quantity    TYPE i
      RETURNING VALUE(rv_cost) TYPE zmbew-salk3
      RAISING   zcx_erp.
  PRIVATE SECTION.
    CLASS-METHODS check_quantity
      IMPORTING iv_quantity TYPE i
      RAISING   zcx_erp.
    CLASS-METHODS change
      IMPORTING iv_matnr    TYPE zmard-matnr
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
    change( iv_matnr    = iv_matnr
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
    change( iv_matnr    = iv_matnr
            iv_quantity = lv_less
            iv_value    = lv_minus ).
  ENDMETHOD.

  METHOD change.
    DATA ls_mard_before TYPE zmard.
    DATA ls_mard_after  TYPE zmard.
    DATA ls_mbew_before TYPE zmbew.
    DATA ls_mbew_after  TYPE zmbew.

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
      ls_mbew_after-waers = c_currency.
      ls_mbew_after-salk3 = iv_value.
      zcl_erp_store=>insert_row( iv_table = 'ZMBEW' is_row = ls_mbew_after ).
    ENDIF.
  ENDMETHOD.
ENDCLASS.
