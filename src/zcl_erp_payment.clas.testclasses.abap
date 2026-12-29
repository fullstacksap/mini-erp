* The test that says M1 is done, from docs/BRIEF.md: sell 2 units at 1,500
* plus 8 percent tax, then deliver, bill and collect.
CLASS ltcl_sales_cycle DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA mv_invoice TYPE zvbrk-vbeln.

    METHODS setup RAISING zcx_erp.
    METHODS teardown.
    METHODS assert_account
      IMPORTING iv_saknr  TYPE zska1-saknr
                iv_debit  TYPE zbseg-dmbtr
                iv_credit TYPE zbseg-dmbtr.
    METHODS the_books_after_one_sale FOR TESTING RAISING zcx_erp.
    METHODS nothing_is_left_open FOR TESTING RAISING zcx_erp.
    METHODS refuses_a_second_payment FOR TESTING RAISING zcx_erp.
    METHODS refuses_the_wrong_amount FOR TESTING.
ENDCLASS.

CLASS ltcl_sales_cycle IMPLEMENTATION.
  METHOD setup.
    DATA ls_header   TYPE zcl_erp_order=>ty_header.
    DATA lt_items    TYPE zcl_erp_order=>ty_items.
    DATA ls_item     TYPE zcl_erp_order=>ty_item.
    DATA lv_delivery TYPE zlikp-vbeln.

    zcl_erp_opening=>start_over( ).
    ls_header-kunnr = 'C1000'.
    ls_item-matnr = 'AC-1000'.
    ls_item-kwmeng = 2.
    APPEND ls_item TO lt_items.
    lv_delivery = zcl_erp_delivery=>create(
      zcl_erp_order=>create( is_header = ls_header it_items = lt_items ) ).
    zcl_erp_delivery=>post_goods_issue( lv_delivery ).
    mv_invoice = zcl_erp_billing=>create( lv_delivery ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK WORK.
  ENDMETHOD.

  METHOD assert_account.
    DATA lt_balances TYPE zcl_erp_ledger=>ty_balances.
    DATA ls_balance  TYPE zcl_erp_ledger=>ty_balance.

    lt_balances = zcl_erp_ledger=>trial_balance( ).
    READ TABLE lt_balances INTO ls_balance WITH KEY saknr = iv_saknr.
    cl_abap_unit_assert=>assert_equals( act = sy-subrc exp = 0 ).
    cl_abap_unit_assert=>assert_equals( act = ls_balance-debit exp = iv_debit msg = |{ iv_saknr } debit| ).
    cl_abap_unit_assert=>assert_equals( act = ls_balance-credit exp = iv_credit msg = |{ iv_saknr } credit| ).
  ENDMETHOD.

  METHOD the_books_after_one_sale.
    DATA lt_balances TYPE zcl_erp_ledger=>ty_balances.
    DATA ls_balance  TYPE zcl_erp_ledger=>ty_balance.
    DATA lv_debit    TYPE zbseg-dmbtr.
    DATA lv_credit   TYPE zbseg-dmbtr.

    zcl_erp_payment=>receive( mv_invoice ).

    cl_abap_unit_assert=>assert_equals( act = zcl_erp_stock=>quantity( 'AC-1000' ) exp = 8 ).
    assert_account( iv_saknr = '100000' iv_debit = '3240.00' iv_credit = '0.00' ).
    assert_account( iv_saknr = '110000' iv_debit = '0.00' iv_credit = '0.00' ).
    assert_account( iv_saknr = '120000' iv_debit = '8000.00' iv_credit = '0.00' ).
    assert_account( iv_saknr = '500000' iv_debit = '2000.00' iv_credit = '0.00' ).
    assert_account( iv_saknr = '400000' iv_debit = '0.00' iv_credit = '3000.00' ).
    assert_account( iv_saknr = '220000' iv_debit = '0.00' iv_credit = '240.00' ).
    assert_account( iv_saknr = '300000' iv_debit = '0.00' iv_credit = '10000.00' ).
    lt_balances = zcl_erp_ledger=>trial_balance( ).
    LOOP AT lt_balances INTO ls_balance.
      lv_debit = lv_debit + ls_balance-debit.
      lv_credit = lv_credit + ls_balance-credit.
    ENDLOOP.
    cl_abap_unit_assert=>assert_equals( act = lv_debit exp = '13240.00' ).
    cl_abap_unit_assert=>assert_equals( act = lv_credit exp = '13240.00' ).
  ENDMETHOD.

  METHOD nothing_is_left_open.
    DATA lv_open TYPE i.

    cl_abap_unit_assert=>assert_equals( act = zcl_erp_payment=>open_amount( mv_invoice ) exp = '3240.00' ).
    zcl_erp_payment=>receive( iv_invoice = mv_invoice iv_amount = '3240.00' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_payment=>open_amount( mv_invoice ) exp = '0.00' ).
    SELECT COUNT( * ) FROM zbseg INTO lv_open
      WHERE mandt = sy-mandt AND kunnr <> space AND augbl = space.
    cl_abap_unit_assert=>assert_equals( act = lv_open exp = 0 ).
  ENDMETHOD.

  METHOD refuses_a_second_payment.
    DATA lx_erp TYPE REF TO zcx_erp.

    zcl_erp_payment=>receive( mv_invoice ).
    TRY.
        zcl_erp_payment=>receive( mv_invoice ).
        cl_abap_unit_assert=>fail( 'one invoice was paid twice' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'ALREADY_PAID' ).
    ENDTRY.
  ENDMETHOD.

  METHOD refuses_the_wrong_amount.
    DATA lx_erp TYPE REF TO zcx_erp.

    TRY.
        zcl_erp_payment=>receive( iv_invoice = mv_invoice iv_amount = '3000.00' ).
        cl_abap_unit_assert=>fail( 'a short payment settled the invoice' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'WRONG_AMOUNT' ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
