CLASS ltcl_view DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA mv_order TYPE zvbak-vbeln.

    METHODS setup RAISING zcx_erp.
    METHODS teardown.
    METHODS assert_next
      IMPORTING iv_text TYPE string
      RAISING   zcx_erp.
    METHODS an_order_names_its_next_step FOR TESTING RAISING zcx_erp.
    METHODS the_slowest_part_counts FOR TESTING RAISING zcx_erp.
    METHODS customers_show_what_they_owe FOR TESTING RAISING zcx_erp.
    METHODS journal_shows_both_sides FOR TESTING RAISING zcx_erp.
ENDCLASS.

CLASS ltcl_view IMPLEMENTATION.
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
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK WORK.
  ENDMETHOD.

  METHOD assert_next.
    DATA lt_orders TYPE zcl_erp_view=>ty_orders.
    DATA ls_order  TYPE zcl_erp_view=>ty_order.

    lt_orders = zcl_erp_view=>orders( ).
    READ TABLE lt_orders INTO ls_order WITH KEY salesorder = mv_order.
    cl_abap_unit_assert=>assert_equals( act = ls_order-nextsteptext exp = iv_text ).
  ENDMETHOD.

  METHOD an_order_names_its_next_step.
    DATA lv_delivery TYPE zlikp-vbeln.
    DATA lv_invoice  TYPE zvbrk-vbeln.

    assert_next( `To deliver` ).
    lv_delivery = zcl_erp_delivery=>create( mv_order ).
    assert_next( `To ship` ).
    zcl_erp_delivery=>post_goods_issue( lv_delivery ).
    assert_next( `To bill` ).
    lv_invoice = zcl_erp_billing=>create( lv_delivery ).
    assert_next( `To collect` ).
    zcl_erp_payment=>receive( lv_invoice ).
    assert_next( `Complete` ).
  ENDMETHOD.

  METHOD the_slowest_part_counts.
    DATA lt_part TYPE zcl_erp_delivery=>ty_items.
    DATA ls_part TYPE zcl_erp_delivery=>ty_item.

* one of two units is paid for, the other has not been delivered
    ls_part-vgpos = '000010'.
    ls_part-lfimg = 1.
    APPEND ls_part TO lt_part.
    DATA lv_delivery TYPE zlikp-vbeln.
    lv_delivery = zcl_erp_delivery=>create( iv_order = mv_order it_items = lt_part ).
    zcl_erp_delivery=>post_goods_issue( lv_delivery ).
    zcl_erp_payment=>receive( zcl_erp_billing=>create( lv_delivery ) ).
    assert_next( `To deliver` ).
  ENDMETHOD.

  METHOD customers_show_what_they_owe.
    DATA lv_delivery  TYPE zlikp-vbeln.
    DATA lt_customers TYPE zcl_erp_view=>ty_customers.
    DATA ls_customer  TYPE zcl_erp_view=>ty_customer.

    lv_delivery = zcl_erp_delivery=>create( mv_order ).
    zcl_erp_delivery=>post_goods_issue( lv_delivery ).
    zcl_erp_billing=>create( lv_delivery ).
    lt_customers = zcl_erp_view=>customers( ).
    READ TABLE lt_customers INTO ls_customer WITH KEY customer = 'C1000'.
    cl_abap_unit_assert=>assert_equals( act = ls_customer-openamount exp = '3240.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls_customer-openamount
                                        exp = zcl_erp_ledger=>balance_of( '110000' ) ).
  ENDMETHOD.

  METHOD journal_shows_both_sides.
    DATA lt_items  TYPE zcl_erp_view=>ty_journal_items.
    DATA ls_item   TYPE zcl_erp_view=>ty_journal_item.
    DATA lt_header TYPE zcl_erp_view=>ty_journals.
    DATA ls_header TYPE zcl_erp_view=>ty_journal.

    lt_header = zcl_erp_view=>journal( ).
    READ TABLE lt_header INTO ls_header INDEX 1.
    cl_abap_unit_assert=>assert_equals( act = ls_header-amount exp = '10000.00' ).
    lt_items = zcl_erp_view=>journal_items( ).
    READ TABLE lt_items INTO ls_item WITH KEY account = '300000'.
    cl_abap_unit_assert=>assert_equals( act = ls_item-credit exp = '10000.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls_item-debit exp = '0.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls_item-accountname exp = 'Equity' ).
  ENDMETHOD.
ENDCLASS.
