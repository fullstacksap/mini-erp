CLASS ltcl_number DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS teardown.
    METHODS set_level
      IMPORTING iv_level TYPE znrlv-nrlevel
      RAISING   zcx_erp.
    METHODS counts_up_inside_its_range FOR TESTING RAISING zcx_erp.
    METHODS goes_on_after_a_restart FOR TESTING RAISING zcx_erp.
    METHODS refuses_past_the_end FOR TESTING RAISING zcx_erp.
    METHODS refuses_an_unknown_range FOR TESTING.
ENDCLASS.

CLASS ltcl_number IMPLEMENTATION.
  METHOD teardown.
    ROLLBACK WORK.
  ENDMETHOD.

  METHOD set_level.
    DATA ls_level TYPE znrlv.

    DELETE FROM znrlv WHERE mandt = sy-mandt AND object = 'BILLING'.
    ls_level-mandt = sy-mandt.
    ls_level-object = 'BILLING'.
    ls_level-nrlevel = iv_level.
    zcl_erp_store=>insert_row( iv_table = 'ZNRLV' is_row = ls_level ).
  ENDMETHOD.

  METHOD counts_up_inside_its_range.
    DATA lv_first  TYPE i.
    DATA lv_second TYPE i.

    lv_first = zcl_erp_number=>next( zcl_erp_number=>c_range-order ).
    lv_second = zcl_erp_number=>next( zcl_erp_number=>c_range-order ).
    cl_abap_unit_assert=>assert_equals( act = lv_second exp = lv_first + 1 ).
    cl_abap_unit_assert=>assert_true( boolc( lv_first BETWEEN 1000001 AND 1999999 ) ).
  ENDMETHOD.

  METHOD goes_on_after_a_restart.
* the database knows 40 invoices more than the counter in memory
    DATA lv_number TYPE i.
    DATA lv_level  TYPE i.

    lv_level = zcl_erp_number=>next( zcl_erp_number=>c_range-billing ).
    lv_level = lv_level + 40.
    set_level( |{ lv_level }| ).
    lv_number = zcl_erp_number=>next( zcl_erp_number=>c_range-billing ).
    cl_abap_unit_assert=>assert_equals( act = lv_number exp = lv_level + 1 ).
  ENDMETHOD.

  METHOD refuses_past_the_end.
    DATA lx_erp TYPE REF TO zcx_erp.

    UPDATE znriv SET tonumber = '3000001' WHERE mandt = sy-mandt AND object = 'BILLING'.
    set_level( '3000001' ).
    TRY.
        zcl_erp_number=>next( zcl_erp_number=>c_range-billing ).
        cl_abap_unit_assert=>fail( 'a number outside the range was handed out' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'NUMBER_RANGE_FULL' ).
    ENDTRY.
  ENDMETHOD.

  METHOD refuses_an_unknown_range.
    DATA lx_erp TYPE REF TO zcx_erp.

    TRY.
        zcl_erp_number=>next( 'NOTHING' ).
        cl_abap_unit_assert=>fail( 'a number came out of no range' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'NO_NUMBER_RANGE' ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
