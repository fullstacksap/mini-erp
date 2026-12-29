CLASS ltcl_delivery DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS setup RAISING zcx_erp.
    METHODS teardown.
    METHODS order
      IMPORTING iv_quantity     TYPE i
      RETURNING VALUE(rv_vbeln) TYPE zvbak-vbeln
      RAISING   zcx_erp.
    METHODS part
      IMPORTING iv_quantity     TYPE i
      RETURNING VALUE(rt_items) TYPE zcl_erp_delivery=>ty_items.
    METHODS a_plan_sets_units_aside FOR TESTING RAISING zcx_erp.
    METHODS goods_issue_moves_both FOR TESTING RAISING zcx_erp.
    METHODS an_order_in_two_parts FOR TESTING RAISING zcx_erp.
    METHODS a_part_takes_what_is_there FOR TESTING RAISING zcx_erp.
    METHODS no_part_of_an_empty_shelf FOR TESTING RAISING zcx_erp.
    METHODS refuses_more_than_the_stock FOR TESTING RAISING zcx_erp.
    METHODS refuses_units_set_aside FOR TESTING RAISING zcx_erp.
    METHODS refuses_more_than_ordered FOR TESTING RAISING zcx_erp.
    METHODS refuses_a_second_delivery FOR TESTING RAISING zcx_erp.
    METHODS refuses_a_second_goods_issue FOR TESTING RAISING zcx_erp.
ENDCLASS.

CLASS ltcl_delivery IMPLEMENTATION.
  METHOD setup.
    zcl_erp_opening=>start_over( ).
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK WORK.
  ENDMETHOD.

  METHOD order.
    DATA ls_header TYPE zcl_erp_order=>ty_header.
    DATA lt_items  TYPE zcl_erp_order=>ty_items.
    DATA ls_item   TYPE zcl_erp_order=>ty_item.

    ls_header-kunnr = 'C1000'.
    ls_item-matnr = 'AC-1000'.
    ls_item-kwmeng = iv_quantity.
    APPEND ls_item TO lt_items.
    rv_vbeln = zcl_erp_order=>create( is_header = ls_header it_items = lt_items ).
  ENDMETHOD.

  METHOD part.
    DATA ls_item TYPE zcl_erp_delivery=>ty_item.

    ls_item-vgpos = '000010'.
    ls_item-lfimg = iv_quantity.
    APPEND ls_item TO rt_items.
  ENDMETHOD.

  METHOD a_plan_sets_units_aside.
    zcl_erp_delivery=>create( order( 2 ) ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_stock=>quantity( 'AC-1000' ) exp = 10 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_delivery=>available( 'AC-1000' ) exp = 8 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_ledger=>balance_of( '500000' ) exp = '0.00' ).
  ENDMETHOD.

  METHOD goods_issue_moves_both.
    DATA lv_delivery TYPE zlikp-vbeln.
    DATA ls_likp     TYPE zlikp.
    DATA ls_mseg     TYPE zmseg.

    lv_delivery = zcl_erp_delivery=>create( order( 2 ) ).
    zcl_erp_delivery=>post_goods_issue( lv_delivery ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_stock=>quantity( 'AC-1000' ) exp = 8 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_delivery=>available( 'AC-1000' ) exp = 8 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_ledger=>balance_of( '500000' ) exp = '2000.00' ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_ledger=>balance_of( '120000' ) exp = '8000.00' ).
* the store and the ledger agree on what is left
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_stock=>value( 'AC-1000' )
                                        exp = zcl_erp_ledger=>balance_of( '120000' ) ).
    ls_likp = zcl_erp_delivery=>header( lv_delivery ).
    cl_abap_unit_assert=>assert_equals( act = ls_likp-wbstk exp = 'C' ).
    SELECT SINGLE * FROM zmseg INTO ls_mseg
      WHERE mandt = sy-mandt AND mblnr = ls_likp-mblnr.
    cl_abap_unit_assert=>assert_equals( act = ls_mseg-vgbel exp = lv_delivery ).
  ENDMETHOD.

  METHOD an_order_in_two_parts.
    DATA lv_order TYPE zvbak-vbeln.
    DATA lt_lips  TYPE zcl_erp_delivery=>ty_lips.
    DATA ls_lips  TYPE zlips.

    lv_order = order( 5 ).
    zcl_erp_delivery=>create( iv_order = lv_order it_items = part( 2 ) ).
* the second delivery is not told how many: it takes the rest
    lt_lips = zcl_erp_delivery=>items( zcl_erp_delivery=>create( lv_order ) ).
    READ TABLE lt_lips INTO ls_lips INDEX 1.
    cl_abap_unit_assert=>assert_equals( act = ls_lips-lfimg exp = 3 ).
  ENDMETHOD.

  METHOD a_part_takes_what_is_there.
    DATA lv_order TYPE zvbak-vbeln.
    DATA lt_lips  TYPE zcl_erp_delivery=>ty_lips.
    DATA ls_lips  TYPE zlips.
    DATA lt_vbap  TYPE zcl_erp_order=>ty_vbap.
    DATA ls_vbap  TYPE zvbap.

    lv_order = order( 12 ).
    lt_lips = zcl_erp_delivery=>items( zcl_erp_delivery=>create( iv_order = lv_order iv_partial = abap_true ) ).
    READ TABLE lt_lips INTO ls_lips INDEX 1.
    cl_abap_unit_assert=>assert_equals( act = ls_lips-lfimg exp = 10 ).
    lt_vbap = zcl_erp_order=>items( lv_order ).
    READ TABLE lt_vbap INTO ls_vbap INDEX 1.
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_delivery=>open_quantity( ls_vbap ) exp = 2 ).
  ENDMETHOD.

  METHOD no_part_of_an_empty_shelf.
    DATA lv_order TYPE zvbak-vbeln.
    DATA lx_erp   TYPE REF TO zcx_erp.

    zcl_erp_delivery=>create( order( 10 ) ).
    lv_order = order( 2 ).
    TRY.
        zcl_erp_delivery=>create( iv_order = lv_order iv_partial = abap_true ).
        cl_abap_unit_assert=>fail( 'an empty delivery was planned' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->get_text( )
                                            exp = 'AC-1000: 2 wanted, 0 available' ).
    ENDTRY.
  ENDMETHOD.

  METHOD refuses_more_than_the_stock.
    DATA lv_order TYPE zvbak-vbeln.
    DATA lx_erp   TYPE REF TO zcx_erp.

    lv_order = order( 11 ).
    TRY.
        zcl_erp_delivery=>create( lv_order ).
        cl_abap_unit_assert=>fail( '11 units were promised from a stock of 10' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->get_text( )
                                            exp = 'AC-1000: 11 wanted, 10 available' ).
    ENDTRY.
  ENDMETHOD.

  METHOD refuses_units_set_aside.
    DATA lv_order TYPE zvbak-vbeln.
    DATA lx_erp   TYPE REF TO zcx_erp.

    zcl_erp_delivery=>create( order( 8 ) ).
    lv_order = order( 3 ).
    TRY.
        zcl_erp_delivery=>create( lv_order ).
        cl_abap_unit_assert=>fail( 'the same unit was promised twice' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'NOT_ENOUGH_STOCK' ).
    ENDTRY.
  ENDMETHOD.

  METHOD refuses_more_than_ordered.
    DATA lv_order TYPE zvbak-vbeln.
    DATA lx_erp   TYPE REF TO zcx_erp.

    lv_order = order( 2 ).
    TRY.
        zcl_erp_delivery=>create( iv_order = lv_order it_items = part( 3 ) ).
        cl_abap_unit_assert=>fail( '3 units were delivered for an order of 2' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'MORE_THAN_ORDERED' ).
    ENDTRY.
  ENDMETHOD.

  METHOD refuses_a_second_delivery.
    DATA lv_order TYPE zvbak-vbeln.
    DATA lx_erp   TYPE REF TO zcx_erp.

    lv_order = order( 2 ).
    zcl_erp_delivery=>create( lv_order ).
    TRY.
        zcl_erp_delivery=>create( lv_order ).
        cl_abap_unit_assert=>fail( 'an order was delivered twice' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'NOTHING_TO_DELIVER' ).
    ENDTRY.
  ENDMETHOD.

  METHOD refuses_a_second_goods_issue.
    DATA lv_delivery TYPE zlikp-vbeln.
    DATA lx_erp      TYPE REF TO zcx_erp.

    lv_delivery = zcl_erp_delivery=>create( order( 2 ) ).
    zcl_erp_delivery=>post_goods_issue( lv_delivery ).
    TRY.
        zcl_erp_delivery=>post_goods_issue( lv_delivery ).
        cl_abap_unit_assert=>fail( 'the same goods left twice' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'ALREADY_ISSUED' ).
    ENDTRY.
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_stock=>quantity( 'AC-1000' ) exp = 8 ).
  ENDMETHOD.
ENDCLASS.

* This one commits, to have something to fall back to.
CLASS ltcl_all_or_nothing DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL DANGEROUS.
  PRIVATE SECTION.
    METHODS teardown.
    METHODS closed_books_keep_the_stock FOR TESTING RAISING zcx_erp.
ENDCLASS.

CLASS ltcl_all_or_nothing IMPLEMENTATION.
  METHOD teardown.
    ROLLBACK WORK.
    zcl_erp_opening=>start_over( ).
    COMMIT WORK.
  ENDMETHOD.

  METHOD closed_books_keep_the_stock.
    DATA ls_header   TYPE zcl_erp_order=>ty_header.
    DATA lt_items    TYPE zcl_erp_order=>ty_items.
    DATA ls_item     TYPE zcl_erp_order=>ty_item.
    DATA lv_delivery TYPE zlikp-vbeln.
    DATA ls_likp     TYPE zlikp.
    DATA lv_moves    TYPE i.
    DATA lx_erp      TYPE REF TO zcx_erp.

    zcl_erp_opening=>start_over( ).
    ls_header-kunnr = 'C1000'.
    ls_item-matnr = 'AC-1000'.
    ls_item-kwmeng = 2.
    APPEND ls_item TO lt_items.
    lv_delivery = zcl_erp_delivery=>create(
      zcl_erp_order=>create( is_header = ls_header it_items = lt_items ) ).
    COMMIT WORK.

* the stock moves first, then the journal finds the period closed
    TRY.
        zcl_erp_delivery=>post_goods_issue( iv_vbeln = lv_delivery iv_date = '20251231' ).
        cl_abap_unit_assert=>fail( 'a goods issue was posted into closed books' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'PERIOD_CLOSED' ).
        ROLLBACK WORK.
    ENDTRY.

    cl_abap_unit_assert=>assert_equals( act = zcl_erp_stock=>quantity( 'AC-1000' ) exp = 10 ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_stock=>value( 'AC-1000' ) exp = '10000.00' ).
    ls_likp = zcl_erp_delivery=>header( lv_delivery ).
    cl_abap_unit_assert=>assert_equals( act = ls_likp-wbstk exp = 'A' ).
    SELECT COUNT( * ) FROM zmseg INTO lv_moves WHERE mandt = sy-mandt.
    cl_abap_unit_assert=>assert_equals( act = lv_moves exp = 1 ).
  ENDMETHOD.
ENDCLASS.
