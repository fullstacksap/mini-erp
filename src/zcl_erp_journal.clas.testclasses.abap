CLASS ltcl_journal DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    DATA ms_header TYPE zcl_erp_journal=>ty_header.
    DATA mt_items  TYPE zcl_erp_journal=>ty_items.

    METHODS setup.
    METHODS teardown.
    METHODS item
      IMPORTING iv_saknr TYPE zbseg-saknr
                iv_shkzg TYPE zbseg-shkzg
                iv_dmbtr TYPE zbseg-dmbtr
                iv_kunnr TYPE zbseg-kunnr OPTIONAL.
    METHODS assert_refused
      IMPORTING iv_code TYPE string.
    METHODS journal_rows
      RETURNING VALUE(rv_rows) TYPE i.
    METHODS posts_header_and_items FOR TESTING RAISING zcx_erp.
    METHODS refuses_unbalanced FOR TESTING.
    METHODS refuses_one_sen_off FOR TESTING.
    METHODS refuses_an_empty_document FOR TESTING.
    METHODS refuses_negative_amounts FOR TESTING.
    METHODS refuses_a_closed_period FOR TESTING.
    METHODS refuses_unknown_accounts FOR TESTING.
    METHODS receivables_need_a_customer FOR TESTING.
    METHODS bank_takes_no_customer FOR TESTING.
    METHODS clears_an_item_once FOR TESTING RAISING zcx_erp.
ENDCLASS.

CLASS ltcl_journal IMPLEMENTATION.
  METHOD setup.
    ms_header-blart = zcl_erp_journal=>c_type-opening.
    ms_header-budat = '20260301'.
    ms_header-bktxt = 'Test'.
  ENDMETHOD.

  METHOD teardown.
    ROLLBACK WORK.
  ENDMETHOD.

  METHOD item.
    DATA ls_item TYPE zcl_erp_journal=>ty_item.

    ls_item-saknr = iv_saknr.
    ls_item-shkzg = iv_shkzg.
    ls_item-dmbtr = iv_dmbtr.
    ls_item-kunnr = iv_kunnr.
    APPEND ls_item TO mt_items.
  ENDMETHOD.

  METHOD journal_rows.
    DATA lv_items TYPE i.

    SELECT COUNT( * ) FROM zbkpf INTO rv_rows WHERE mandt = sy-mandt.
    SELECT COUNT( * ) FROM zbseg INTO lv_items WHERE mandt = sy-mandt.
    rv_rows = rv_rows + lv_items.
  ENDMETHOD.

  METHOD assert_refused.
    DATA lx_erp    TYPE REF TO zcx_erp.
    DATA lv_before TYPE i.

    lv_before = journal_rows( ).
    TRY.
        zcl_erp_journal=>post( is_header = ms_header it_items = mt_items ).
        cl_abap_unit_assert=>fail( |{ iv_code } was not refused| ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = iv_code ).
    ENDTRY.
* the check comes before the write: nothing to roll back
    cl_abap_unit_assert=>assert_equals( act = journal_rows( ) exp = lv_before ).
  ENDMETHOD.

  METHOD posts_header_and_items.
    DATA lv_belnr TYPE zbkpf-belnr.
    DATA ls_bkpf  TYPE zbkpf.
    DATA lt_bseg  TYPE STANDARD TABLE OF zbseg WITH DEFAULT KEY.
    DATA ls_bseg  TYPE zbseg.

    item( iv_saknr = '120000' iv_shkzg = 'S' iv_dmbtr = '10000.00' ).
    item( iv_saknr = '300000' iv_shkzg = 'H' iv_dmbtr = '10000.00' ).
    lv_belnr = zcl_erp_journal=>post( is_header = ms_header it_items = mt_items ).

    SELECT SINGLE * FROM zbkpf INTO ls_bkpf WHERE mandt = sy-mandt AND belnr = lv_belnr.
    cl_abap_unit_assert=>assert_equals( act = ls_bkpf-waers exp = 'MYR' ).
    SELECT * FROM zbseg INTO TABLE lt_bseg
      WHERE mandt = sy-mandt AND belnr = lv_belnr ORDER BY buzei.
    cl_abap_unit_assert=>assert_equals( act = lines( lt_bseg ) exp = 2 ).
    READ TABLE lt_bseg INTO ls_bseg INDEX 2.
    cl_abap_unit_assert=>assert_equals( act = ls_bseg-buzei exp = '002' ).
    cl_abap_unit_assert=>assert_equals( act = ls_bseg-saknr exp = '300000' ).
    cl_abap_unit_assert=>assert_equals( act = ls_bseg-dmbtr exp = '10000.00' ).
  ENDMETHOD.

  METHOD refuses_unbalanced.
    item( iv_saknr = '100000' iv_shkzg = 'S' iv_dmbtr = '100.00' ).
    item( iv_saknr = '300000' iv_shkzg = 'H' iv_dmbtr = '90.00' ).
    assert_refused( 'NOT_BALANCED' ).
  ENDMETHOD.

  METHOD refuses_one_sen_off.
    item( iv_saknr = '100000' iv_shkzg = 'S' iv_dmbtr = '0.10' ).
    item( iv_saknr = '100000' iv_shkzg = 'S' iv_dmbtr = '0.20' ).
    item( iv_saknr = '300000' iv_shkzg = 'H' iv_dmbtr = '0.31' ).
    assert_refused( 'NOT_BALANCED' ).
  ENDMETHOD.

  METHOD refuses_an_empty_document.
    assert_refused( 'NOT_BALANCED' ).
  ENDMETHOD.

  METHOD refuses_negative_amounts.
    item( iv_saknr = '100000' iv_shkzg = 'S' iv_dmbtr = '-5.00' ).
    item( iv_saknr = '300000' iv_shkzg = 'H' iv_dmbtr = '-5.00' ).
    assert_refused( 'BAD_AMOUNT' ).
  ENDMETHOD.

  METHOD refuses_a_closed_period.
    ms_header-budat = '20251231'.
    item( iv_saknr = '100000' iv_shkzg = 'S' iv_dmbtr = '5.00' ).
    item( iv_saknr = '300000' iv_shkzg = 'H' iv_dmbtr = '5.00' ).
    assert_refused( 'PERIOD_CLOSED' ).
  ENDMETHOD.

  METHOD refuses_unknown_accounts.
    item( iv_saknr = '100000' iv_shkzg = 'S' iv_dmbtr = '5.00' ).
    item( iv_saknr = '999999' iv_shkzg = 'H' iv_dmbtr = '5.00' ).
    assert_refused( 'NO_ACCOUNT' ).
  ENDMETHOD.

  METHOD receivables_need_a_customer.
    item( iv_saknr = '110000' iv_shkzg = 'S' iv_dmbtr = '5.00' ).
    item( iv_saknr = '400000' iv_shkzg = 'H' iv_dmbtr = '5.00' ).
    assert_refused( 'CUSTOMER_MISSING' ).
  ENDMETHOD.

  METHOD bank_takes_no_customer.
    item( iv_saknr = '100000' iv_shkzg = 'S' iv_dmbtr = '5.00' iv_kunnr = 'C1000' ).
    item( iv_saknr = '400000' iv_shkzg = 'H' iv_dmbtr = '5.00' ).
    assert_refused( 'CUSTOMER_NOT_ALLOWED' ).
  ENDMETHOD.

  METHOD clears_an_item_once.
    DATA lv_belnr TYPE zbkpf-belnr.
    DATA ls_bseg  TYPE zbseg.
    DATA lx_erp   TYPE REF TO zcx_erp.

    item( iv_saknr = '110000' iv_shkzg = 'S' iv_dmbtr = '5.00' iv_kunnr = 'C1000' ).
    item( iv_saknr = '400000' iv_shkzg = 'H' iv_dmbtr = '5.00' ).
    lv_belnr = zcl_erp_journal=>post( is_header = ms_header it_items = mt_items ).
    zcl_erp_journal=>clear_item( iv_belnr = lv_belnr iv_clearing = 'PAY1' iv_date = '20260302' ).
    SELECT SINGLE * FROM zbseg INTO ls_bseg
      WHERE mandt = sy-mandt AND belnr = lv_belnr AND buzei = '001'.
    cl_abap_unit_assert=>assert_equals( act = ls_bseg-augbl exp = 'PAY1' ).
    cl_abap_unit_assert=>assert_equals( act = ls_bseg-dmbtr exp = '5.00' ).
    TRY.
        zcl_erp_journal=>clear_item( iv_belnr = lv_belnr iv_clearing = 'PAY2' iv_date = '20260302' ).
        cl_abap_unit_assert=>fail( 'one invoice was settled twice' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'ALREADY_CLEARED' ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
