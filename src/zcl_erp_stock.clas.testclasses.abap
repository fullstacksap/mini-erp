CLASS ltcl_stock DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    CONSTANTS c_material TYPE zmard-matnr VALUE 'AC-1000'.

    DATA mv_line TYPE i.

    METHODS setup.
    METHODS teardown.
    METHODS movement
      RETURNING VALUE(rs_movement) TYPE zcl_erp_stock=>ty_movement.
    METHODS assert_stock
      IMPORTING iv_quantity TYPE i
                iv_value    TYPE zmbew-salk3.
    METHODS movement_says_why FOR TESTING RAISING zcx_erp.
    METHODS issue_takes_its_share FOR TESTING RAISING zcx_erp.
    METHODS receipts_average_the_cost FOR TESTING RAISING zcx_erp.
    METHODS last_unit_leaves_no_value FOR TESTING RAISING zcx_erp.
    METHODS refuses_more_than_there_is FOR TESTING RAISING zcx_erp.
    METHODS refuses_zero_and_less FOR TESTING RAISING zcx_erp.
ENDCLASS.

CLASS ltcl_stock IMPLEMENTATION.
  METHOD setup.
    DELETE FROM zmard WHERE mandt = sy-mandt.
    DELETE FROM zmbew WHERE mandt = sy-mandt.
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK WORK.
  ENDMETHOD.

  METHOD movement.
    mv_line = mv_line + 1.
    rs_movement-mblnr = 'TEST'.
    rs_movement-zeile = mv_line.
    rs_movement-bwart = zcl_erp_stock=>c_movement-goods_issue.
    rs_movement-budat = '20260301'.
    rs_movement-vgbel = 'D1'.
  ENDMETHOD.

  METHOD movement_says_why.
    DATA ls_mseg TYPE zmseg.

    zcl_erp_stock=>receive( is_movement = movement( ) iv_matnr = c_material iv_quantity = 10 iv_value = '10000.00' ).
    zcl_erp_stock=>issue( is_movement = movement( ) iv_matnr = c_material iv_quantity = 2 ).
    SELECT SINGLE * FROM zmseg INTO ls_mseg
      WHERE mandt = sy-mandt AND mblnr = 'TEST' AND zeile = '0002'.
    cl_abap_unit_assert=>assert_equals( act = ls_mseg-shkzg exp = 'H' ).
    cl_abap_unit_assert=>assert_equals( act = ls_mseg-menge exp = 2 ).
    cl_abap_unit_assert=>assert_equals( act = ls_mseg-dmbtr exp = '2000.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls_mseg-vgbel exp = 'D1' ).
  ENDMETHOD.

  METHOD assert_stock.
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_stock=>quantity( c_material ) exp = iv_quantity ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_stock=>value( c_material ) exp = iv_value ).
  ENDMETHOD.

  METHOD issue_takes_its_share.
    zcl_erp_stock=>receive( is_movement = movement( ) iv_matnr = c_material iv_quantity = 10 iv_value = '10000.00' ).
    cl_abap_unit_assert=>assert_equals(
      act = zcl_erp_stock=>issue( is_movement = movement( ) iv_matnr = c_material iv_quantity = 2 )
      exp = '2000.00' ).
    assert_stock( iv_quantity = 8 iv_value = '8000.00' ).
  ENDMETHOD.

  METHOD receipts_average_the_cost.
* 1 at 1,000 and 3 at 1,200 make 4 at 1,150
    zcl_erp_stock=>receive( is_movement = movement( ) iv_matnr = c_material iv_quantity = 1 iv_value = '1000.00' ).
    zcl_erp_stock=>receive( is_movement = movement( ) iv_matnr = c_material iv_quantity = 3 iv_value = '3600.00' ).
    cl_abap_unit_assert=>assert_equals(
      act = zcl_erp_stock=>issue( is_movement = movement( ) iv_matnr = c_material iv_quantity = 1 )
      exp = '1150.00' ).
  ENDMETHOD.

  METHOD last_unit_leaves_no_value.
* 100.00 over 3 units: 33.33, then half of 66.67, then all of what is left
    zcl_erp_stock=>receive( is_movement = movement( ) iv_matnr = c_material iv_quantity = 3 iv_value = '100.00' ).
    cl_abap_unit_assert=>assert_equals(
      act = zcl_erp_stock=>issue( is_movement = movement( ) iv_matnr = c_material iv_quantity = 1 )
      exp = '33.33' ).
    zcl_erp_stock=>issue( is_movement = movement( ) iv_matnr = c_material iv_quantity = 1 ).
    zcl_erp_stock=>issue( is_movement = movement( ) iv_matnr = c_material iv_quantity = 1 ).
    assert_stock( iv_quantity = 0 iv_value = '0.00' ).
  ENDMETHOD.

  METHOD refuses_more_than_there_is.
    DATA lx_erp TYPE REF TO zcx_erp.

    zcl_erp_stock=>receive( is_movement = movement( ) iv_matnr = c_material iv_quantity = 10 iv_value = '10000.00' ).
    TRY.
        zcl_erp_stock=>issue( is_movement = movement( ) iv_matnr = c_material iv_quantity = 11 ).
        cl_abap_unit_assert=>fail( '11 units left a stock of 10' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'NOT_ENOUGH_STOCK' ).
        cl_abap_unit_assert=>assert_equals( act = lx_erp->get_text( )
                                            exp = 'AC-1000: 11 wanted, 10 in stock' ).
    ENDTRY.
    assert_stock( iv_quantity = 10 iv_value = '10000.00' ).
  ENDMETHOD.

  METHOD refuses_zero_and_less.
    DATA lx_erp TYPE REF TO zcx_erp.

    zcl_erp_stock=>receive( is_movement = movement( ) iv_matnr = c_material iv_quantity = 10 iv_value = '10000.00' ).
    TRY.
        zcl_erp_stock=>issue( is_movement = movement( ) iv_matnr = c_material iv_quantity = -5 ).
        cl_abap_unit_assert=>fail( 'issuing -5 units would add stock' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'BAD_QUANTITY' ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
