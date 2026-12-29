CLASS ltcl_store DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS teardown.
    METHODS customer
      IMPORTING iv_name         TYPE csequence
      RETURNING VALUE(rs_kna1) TYPE zkna1.
    METHODS name_of_test_customer
      RETURNING VALUE(rv_name) TYPE zkna1-name1.
    METHODS inserts_and_updates FOR TESTING RAISING zcx_erp.
    METHODS updates_only_its_own_row FOR TESTING RAISING zcx_erp.
    METHODS refuses_a_duplicate FOR TESTING RAISING zcx_erp.
    METHODS refuses_an_unknown_row FOR TESTING.
    METHODS rollback_undoes_both FOR TESTING RAISING zcx_erp.
ENDCLASS.

CLASS ltcl_store IMPLEMENTATION.
  METHOD teardown.
    ROLLBACK WORK.
  ENDMETHOD.

  METHOD customer.
    rs_kna1-mandt = sy-mandt.
    rs_kna1-kunnr = 'T1'.
    rs_kna1-name1 = iv_name.
  ENDMETHOD.

  METHOD name_of_test_customer.
    SELECT SINGLE name1 FROM zkna1 INTO rv_name
      WHERE mandt = sy-mandt AND kunnr = 'T1'.
  ENDMETHOD.

  METHOD inserts_and_updates.
    zcl_erp_store=>insert_row( iv_table = 'ZKNA1' is_row = customer( 'First' ) ).
    zcl_erp_store=>update_row( iv_table = 'ZKNA1' is_before = customer( 'First' ) is_after = customer( 'Second' ) ).
    cl_abap_unit_assert=>assert_equals( act = name_of_test_customer( ) exp = 'Second' ).
  ENDMETHOD.

  METHOD updates_only_its_own_row.
    DATA lv_others TYPE i.

    zcl_erp_store=>insert_row( iv_table = 'ZKNA1' is_row = customer( 'First' ) ).
    zcl_erp_store=>update_row( iv_table = 'ZKNA1' is_before = customer( 'First' ) is_after = customer( 'Second' ) ).
    SELECT COUNT( * ) FROM zkna1 INTO lv_others
      WHERE mandt = sy-mandt AND name1 = 'Second'.
    cl_abap_unit_assert=>assert_equals( act = lv_others exp = 1 ).
  ENDMETHOD.

  METHOD refuses_a_duplicate.
    DATA lx_erp TYPE REF TO zcx_erp.

    zcl_erp_store=>insert_row( iv_table = 'ZKNA1' is_row = customer( 'First' ) ).
    TRY.
        zcl_erp_store=>insert_row( iv_table = 'ZKNA1' is_row = customer( 'Again' ) ).
        cl_abap_unit_assert=>fail( 'a second row with the same key was accepted' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'DUPLICATE_ROW' ).
    ENDTRY.
  ENDMETHOD.

  METHOD refuses_an_unknown_row.
    DATA lx_erp  TYPE REF TO zcx_erp.
    DATA ls_none TYPE zkna1.

    TRY.
        zcl_erp_store=>update_row( iv_table = 'ZKNA1' is_before = ls_none is_after = customer( 'Nobody' ) ).
        cl_abap_unit_assert=>fail( 'an update of nothing was accepted' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'ROW_NOT_FOUND' ).
    ENDTRY.
  ENDMETHOD.

  METHOD rollback_undoes_both.
    zcl_erp_store=>insert_row( iv_table = 'ZKNA1' is_row = customer( 'First' ) ).
    zcl_erp_store=>update_row( iv_table = 'ZKNA1' is_before = customer( 'First' ) is_after = customer( 'Second' ) ).
    ROLLBACK WORK.
    cl_abap_unit_assert=>assert_initial( name_of_test_customer( ) ).
  ENDMETHOD.
ENDCLASS.
