CLASS ltcl_billing DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA mv_order    TYPE zvbak-vbeln.
    DATA mv_delivery TYPE zlikp-vbeln.

    METHODS setup RAISING zcx_erp.
    METHODS teardown.
    METHODS posts_revenue_and_tax FOR TESTING RAISING zcx_erp.
    METHODS keeps_the_promised_price FOR TESTING RAISING zcx_erp.
    METHODS refuses_goods_still_here FOR TESTING.
    METHODS refuses_to_bill_twice FOR TESTING RAISING zcx_erp.
ENDCLASS.

CLASS ltcl_billing IMPLEMENTATION.
  METHOD setup.
    DATA ls_header TYPE zcl_erp_order=>ty_header.
    DATA lt_items  TYPE zcl_erp_order=>ty_items.
    DATA ls_item   TYPE zcl_erp_order=>ty_item.

    zcl_erp_opening=>start_over( ).
    ls_header-kunnr = 'C1000'.
    ls_item-matnr = 'AC-1000'.
    ls_item-kwmeng = 2.
    APPEND ls_item TO lt_items.
    mv_order = zcl_erp_order=>create( is_header = ls_header it_items = lt_items ).
    mv_delivery = zcl_erp_delivery=>create( mv_order ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK WORK.
  ENDMETHOD.

  METHOD posts_revenue_and_tax.
    DATA ls_vbrk TYPE zvbrk.

    zcl_erp_delivery=>post_goods_issue( mv_delivery ).
    ls_vbrk = zcl_erp_billing=>header( zcl_erp_billing=>create( mv_delivery ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_vbrk-netwr exp = '3000.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls_vbrk-mwsbk exp = '240.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls_vbrk-aubel exp = mv_order ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_ledger=>balance_of( '110000' ) exp = '3240.00' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_ledger=>balance_of( '400000' ) exp = '-3000.00' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_ledger=>balance_of( '220000' ) exp = '-240.00' ).
  ENDMETHOD.

  METHOD keeps_the_promised_price.
    DATA ls_vbrk TYPE zvbrk.

    zcl_erp_delivery=>post_goods_issue( mv_delivery ).
    UPDATE zprice SET kbetr = '9999.00' WHERE mandt = sy-mandt AND matnr = 'AC-1000'.
    ls_vbrk = zcl_erp_billing=>header( zcl_erp_billing=>create( mv_delivery ) ).
    cl_abap_unit_assert=>assert_equals( act = ls_vbrk-netwr exp = '3000.00' ).
  ENDMETHOD.

  METHOD refuses_goods_still_here.
    DATA lx_erp TYPE REF TO zcx_erp.

    TRY.
        zcl_erp_billing=>create( mv_delivery ).
        cl_abap_unit_assert=>fail( 'goods in the store were billed' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'NOT_ISSUED' ).
    ENDTRY.
  ENDMETHOD.

  METHOD refuses_to_bill_twice.
    DATA lx_erp TYPE REF TO zcx_erp.

    zcl_erp_delivery=>post_goods_issue( mv_delivery ).
    zcl_erp_billing=>create( mv_delivery ).
    TRY.
        zcl_erp_billing=>create( mv_delivery ).
        cl_abap_unit_assert=>fail( 'one delivery was billed twice' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'ALREADY_BILLED' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_ledger=>balance_of( '400000' ) exp = '-3000.00' ).
  ENDMETHOD.
ENDCLASS.
