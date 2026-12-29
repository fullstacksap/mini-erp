CLASS ltcl_opening DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS setup RAISING zcx_erp.
    METHODS teardown.
    METHODS balance_sheet_of_day_one FOR TESTING.
    METHODS posts_only_once FOR TESTING RAISING zcx_erp.
    METHODS both_sides_agree FOR TESTING.
ENDCLASS.

CLASS ltcl_opening IMPLEMENTATION.
  METHOD setup.
    zcl_erp_opening=>start_over( ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK WORK.
  ENDMETHOD.

  METHOD balance_sheet_of_day_one.
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_stock=>quantity( 'AC-1000' ) exp = 10 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_stock=>value( 'AC-1000' ) exp = '10000.00' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_ledger=>balance_of( '120000' ) exp = '10000.00' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_ledger=>balance_of( '300000' ) exp = '-10000.00' ).
  ENDMETHOD.

  METHOD posts_only_once.
    cl_abap_unit_assert=>assert_false( zcl_erp_opening=>ensure( ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_stock=>quantity( 'AC-1000' ) exp = 10 ).
  ENDMETHOD.

  METHOD both_sides_agree.
    DATA lt_balances TYPE zcl_erp_ledger=>ty_balances.
    DATA ls_balance  TYPE zcl_erp_ledger=>ty_balance.
    DATA lv_debit    TYPE zbseg-dmbtr.
    DATA lv_credit   TYPE zbseg-dmbtr.

    lt_balances = zcl_erp_ledger=>trial_balance( ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_balances ) exp = 7 ).
    LOOP AT lt_balances INTO ls_balance.
      lv_debit = lv_debit + ls_balance-debit.
      lv_credit = lv_credit + ls_balance-credit.
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( act = lv_debit exp = '10000.00' ).
    cl_abap_unit_assert=>assert_equals( act = lv_credit exp = '10000.00' ).
  ENDMETHOD.
ENDCLASS.
