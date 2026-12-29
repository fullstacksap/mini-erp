CLASS ltcl_money DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    METHODS tax_on_the_m1_order FOR TESTING.
    METHODS half_a_sen_rounds_up FOR TESTING.
    METHODS credit_mirrors_debit FOR TESTING.
ENDCLASS.

CLASS ltcl_money IMPLEMENTATION.
  METHOD tax_on_the_m1_order.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_erp_money=>percent_of( iv_amount = '3000.00' iv_rate = '8.00' )
      exp = '240.00' ).
  ENDMETHOD.

  METHOD half_a_sen_rounds_up.
* 10 percent of 12.55 is 1.255: the case floating point gets wrong
    cl_abap_unit_assert=>assert_equals(
      act = zcl_erp_money=>percent_of( iv_amount = '12.55' iv_rate = '10.00' )
      exp = '1.26' ).
  ENDMETHOD.

  METHOD credit_mirrors_debit.
    cl_abap_unit_assert=>assert_equals(
      act = zcl_erp_money=>percent_of( iv_amount = '-12.55' iv_rate = '10.00' )
      exp = '-1.26' ).
  ENDMETHOD.
ENDCLASS.
