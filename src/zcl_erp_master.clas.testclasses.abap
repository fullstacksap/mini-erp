CLASS ltcl_master DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS seed_data_is_there FOR TESTING RAISING zcx_erp.
    METHODS every_event_has_an_account FOR TESTING RAISING zcx_erp.
    METHODS names_the_missing_customer FOR TESTING.
    METHODS asks_for_a_customer FOR TESTING.
    METHODS names_the_missing_material FOR TESTING.
    METHODS names_the_missing_account FOR TESTING.
ENDCLASS.

CLASS ltcl_master IMPLEMENTATION.
  METHOD seed_data_is_there.
    DATA ls_kna1 TYPE zkna1.
    DATA ls_mara TYPE zmara.
    DATA ls_ska1 TYPE zska1.

    ls_kna1 = zcl_erp_master=>customer( 'C1000' ).
    cl_abap_unit_assert=>assert_equals( act = ls_kna1-name1 exp = 'Kedai Kopi Seri Pagi' ).
    ls_mara = zcl_erp_master=>material( 'AC-1000' ).
    cl_abap_unit_assert=>assert_equals( act = ls_mara-meins exp = 'EA' ).
    ls_ska1 = zcl_erp_master=>gl_account( '110000' ).
    cl_abap_unit_assert=>assert_equals( act = ls_ska1-mitkz exp = 'D' ).
  ENDMETHOD.

  METHOD every_event_has_an_account.
    DATA lt_event TYPE STANDARD TABLE OF zt030 WITH DEFAULT KEY.
    DATA ls_event TYPE zt030.

    SELECT * FROM zt030 INTO TABLE lt_event WHERE mandt = sy-mandt.
    cl_abap_unit_assert=>assert_equals( act = lines( lt_event ) exp = 7 ).
    LOOP AT lt_event INTO ls_event.
      zcl_erp_master=>gl_account( zcl_erp_master=>account_for( ls_event-ktosl ) ).
    ENDLOOP.
  ENDMETHOD.

  METHOD names_the_missing_customer.
    DATA lx_erp TYPE REF TO zcx_erp.
    TRY.
        zcl_erp_master=>customer( 'C9' ).
        cl_abap_unit_assert=>fail( 'customer C9 does not exist' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->get_text( ) exp = 'There is no customer "C9"' ).
    ENDTRY.
  ENDMETHOD.

  METHOD asks_for_a_customer.
    DATA lx_erp TYPE REF TO zcx_erp.
    TRY.
        zcl_erp_master=>customer( '' ).
        cl_abap_unit_assert=>fail( 'nobody is not a customer' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->get_text( ) exp = 'Choose a customer' ).
    ENDTRY.
  ENDMETHOD.

  METHOD names_the_missing_material.
    DATA lx_erp TYPE REF TO zcx_erp.
    TRY.
        zcl_erp_master=>material( 'FAN' ).
        cl_abap_unit_assert=>fail( 'material FAN does not exist' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'NO_MATERIAL' ).
    ENDTRY.
  ENDMETHOD.

  METHOD names_the_missing_account.
    DATA lx_erp TYPE REF TO zcx_erp.
    TRY.
        zcl_erp_master=>gl_account( '999999' ).
        cl_abap_unit_assert=>fail( 'account 999999 does not exist' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'NO_ACCOUNT' ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
