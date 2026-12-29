CLASS ltcl_order DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA ms_header TYPE zcl_erp_order=>ty_header.
    DATA mt_items  TYPE zcl_erp_order=>ty_items.

    METHODS setup RAISING zcx_erp.
    METHODS teardown.
    METHODS item
      IMPORTING iv_matnr    TYPE zvbap-matnr
                iv_quantity TYPE i.
    METHODS assert_refused
      IMPORTING iv_code TYPE string.
    METHODS adds_up_its_items FOR TESTING RAISING zcx_erp.
    METHODS moves_no_stock_and_no_money FOR TESTING RAISING zcx_erp.
    METHODS is_dated_today_by_default FOR TESTING RAISING zcx_erp.
    METHODS refuses_unknown_customers FOR TESTING.
    METHODS refuses_unknown_materials FOR TESTING.
    METHODS refuses_an_empty_order FOR TESTING.
    METHODS refuses_zero_units FOR TESTING.
ENDCLASS.

CLASS ltcl_order IMPLEMENTATION.
  METHOD setup.
    zcl_erp_opening=>start_over( ).
    ms_header-kunnr = 'C1000'.
    ms_header-audat = '20260301'.
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK WORK.
  ENDMETHOD.

  METHOD item.
    DATA ls_item TYPE zcl_erp_order=>ty_item.

    ls_item-matnr = iv_matnr.
    ls_item-kwmeng = iv_quantity.
    APPEND ls_item TO mt_items.
  ENDMETHOD.

  METHOD assert_refused.
    DATA lx_erp    TYPE REF TO zcx_erp.
    DATA lv_orders TYPE i.

    TRY.
        zcl_erp_order=>create( is_header = ms_header it_items = mt_items ).
        cl_abap_unit_assert=>fail( |{ iv_code } was not refused| ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = iv_code ).
    ENDTRY.
    SELECT COUNT( * ) FROM zvbak INTO lv_orders WHERE mandt = sy-mandt.
    cl_abap_unit_assert=>assert_equals( act = lv_orders exp = 0 ).
  ENDMETHOD.

  METHOD adds_up_its_items.
    DATA lv_vbeln TYPE zvbak-vbeln.
    DATA ls_vbak  TYPE zvbak.
    DATA lt_vbap  TYPE zcl_erp_order=>ty_vbap.
    DATA ls_vbap  TYPE zvbap.

    item( iv_matnr = 'AC-1000' iv_quantity = 2 ).
    item( iv_matnr = 'AC-2000' iv_quantity = 1 ).
    lv_vbeln = zcl_erp_order=>create( is_header = ms_header it_items = mt_items ).
    ls_vbak = zcl_erp_order=>header( lv_vbeln ).
    cl_abap_unit_assert=>assert_equals( act = ls_vbak-netwr exp = '7200.00' ).
    cl_abap_unit_assert=>assert_equals( act = ls_vbak-mwsbp exp = '576.00' ).
    lt_vbap = zcl_erp_order=>items( lv_vbeln ).
    cl_abap_unit_assert=>assert_equals( act = lines( lt_vbap ) exp = 2 ).
    READ TABLE lt_vbap INTO ls_vbap INDEX 2.
    cl_abap_unit_assert=>assert_equals( act = ls_vbap-posnr exp = '000020' ).
    cl_abap_unit_assert=>assert_equals( act = ls_vbap-netwr exp = '4200.00' ).
  ENDMETHOD.

  METHOD moves_no_stock_and_no_money.
    DATA lv_before TYPE i.
    DATA lv_after  TYPE i.

    SELECT COUNT( * ) FROM zbkpf INTO lv_before WHERE mandt = sy-mandt.
    item( iv_matnr = 'AC-1000' iv_quantity = 2 ).
    zcl_erp_order=>create( is_header = ms_header it_items = mt_items ).
    SELECT COUNT( * ) FROM zbkpf INTO lv_after WHERE mandt = sy-mandt.
    cl_abap_unit_assert=>assert_equals( act = lv_after exp = lv_before ).
    cl_abap_unit_assert=>assert_equals( act = zcl_erp_stock=>quantity( 'AC-1000' ) exp = 10 ).
  ENDMETHOD.

  METHOD is_dated_today_by_default.
    DATA lv_vbeln TYPE zvbak-vbeln.
    DATA ls_vbak  TYPE zvbak.

    CLEAR ms_header-audat.
    item( iv_matnr = 'AC-1000' iv_quantity = 1 ).
    lv_vbeln = zcl_erp_order=>create( is_header = ms_header it_items = mt_items ).
    ls_vbak = zcl_erp_order=>header( lv_vbeln ).
    cl_abap_unit_assert=>assert_equals( act = ls_vbak-audat exp = zcl_erp_master=>today( ) ).
  ENDMETHOD.

  METHOD refuses_unknown_customers.
    ms_header-kunnr = 'C9'.
    item( iv_matnr = 'AC-1000' iv_quantity = 1 ).
    assert_refused( 'NO_CUSTOMER' ).
  ENDMETHOD.

  METHOD refuses_unknown_materials.
* the first item is fine: the order must not be saved with half its items
    item( iv_matnr = 'AC-1000' iv_quantity = 1 ).
    item( iv_matnr = 'FAN' iv_quantity = 1 ).
    assert_refused( 'NO_MATERIAL' ).
  ENDMETHOD.

  METHOD refuses_an_empty_order.
    assert_refused( 'NO_ITEMS' ).
  ENDMETHOD.

  METHOD refuses_zero_units.
    item( iv_matnr = 'AC-1000' iv_quantity = 0 ).
    assert_refused( 'BAD_QUANTITY' ).
  ENDMETHOD.
ENDCLASS.
