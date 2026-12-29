CLASS ltcl_pricing DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS teardown.
    METHODS two_units_with_tax FOR TESTING RAISING zcx_erp.
    METHODS a_new_price_waits_for_its_day FOR TESTING RAISING zcx_erp.
    METHODS refuses_without_a_price FOR TESTING.
ENDCLASS.

CLASS ltcl_pricing IMPLEMENTATION.
  METHOD teardown.
    ROLLBACK WORK.
  ENDMETHOD.

  METHOD two_units_with_tax.
    DATA ls_price TYPE zcl_erp_pricing=>ty_price.

    ls_price = zcl_erp_pricing=>price( iv_matnr = 'AC-1000' iv_quantity = 2 iv_date = '20260301' ).
    cl_abap_unit_assert=>assert_equals( act = ls_price-netpr exp = '1500.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls_price-netwr exp = '3000.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls_price-kbetr exp = '8.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls_price-mwsbp exp = '240.00' ).
  ENDMETHOD.

  METHOD a_new_price_waits_for_its_day.
    DATA ls_new   TYPE zprice.
    DATA ls_price TYPE zcl_erp_pricing=>ty_price.

    ls_new-mandt = sy-mandt.
    ls_new-matnr = 'AC-1000'.
    ls_new-datab = '20270101'.
    ls_new-waers = 'MYR'.
    ls_new-kbetr = '1600.00'.
    zcl_erp_store=>insert_row( iv_table = 'ZPRICE' is_row = ls_new ).
    ls_price = zcl_erp_pricing=>price( iv_matnr = 'AC-1000' iv_quantity = 1 iv_date = '20261231' ).
    cl_abap_unit_assert=>assert_equals( act = ls_price-netpr exp = '1500.00' ).
    ls_price = zcl_erp_pricing=>price( iv_matnr = 'AC-1000' iv_quantity = 1 iv_date = '20270101' ).
    cl_abap_unit_assert=>assert_equals( act = ls_price-netpr exp = '1600.00' ).
  ENDMETHOD.

  METHOD refuses_without_a_price.
    DATA lx_erp TYPE REF TO zcx_erp.

    TRY.
        zcl_erp_pricing=>price( iv_matnr = 'AC-1000' iv_quantity = 1 iv_date = '20251231' ).
        cl_abap_unit_assert=>fail( 'a price came out of nowhere' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->get_text( )
                                            exp = 'AC-1000 has no price on 2025-12-31' ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
