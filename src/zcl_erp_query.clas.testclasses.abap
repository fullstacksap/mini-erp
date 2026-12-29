CLASS ltcl_query DEFINITION FINAL FOR TESTING DURATION SHORT RISK LEVEL HARMLESS.
  PRIVATE SECTION.
    TYPES: BEGIN OF ty_row,
             name   TYPE c LENGTH 10,
             amount TYPE p LENGTH 8 DECIMALS 2,
           END OF ty_row.
    DATA mt_rows   TYPE STANDARD TABLE OF ty_row WITH DEFAULT KEY.
    DATA mt_filter TYPE /iwbep/t_mgw_select_option.
    DATA mt_order  TYPE /iwbep/t_mgw_sorting_order.

    METHODS setup.
    METHODS row
      IMPORTING iv_name   TYPE csequence
                iv_amount TYPE ty_row-amount.
    METHODS filter
      IMPORTING iv_property TYPE string
                iv_sign     TYPE c DEFAULT 'I'
                iv_option   TYPE csequence
                iv_low      TYPE string
                iv_high     TYPE string OPTIONAL.
    METHODS order
      IMPORTING iv_property TYPE string
                iv_order    TYPE string.
    METHODS names
      RETURNING VALUE(rv_names) TYPE string.
    METHODS amounts_sort_as_numbers FOR TESTING RAISING zcx_erp.
    METHODS equals_keep_the_next_order FOR TESTING RAISING zcx_erp.
    METHODS filters_a_range_of_amounts FOR TESTING RAISING zcx_erp.
    METHODS filters_by_pattern FOR TESTING RAISING zcx_erp.
    METHODS an_excluded_value_is_gone FOR TESTING RAISING zcx_erp.
    METHODS counts_before_it_pages FOR TESTING RAISING zcx_erp.
    METHODS refuses_an_unknown_property FOR TESTING.
ENDCLASS.

CLASS ltcl_query IMPLEMENTATION.
  METHOD setup.
    row( iv_name = 'Bukit' iv_amount = '900.00' ).
    row( iv_name = 'Ampang' iv_amount = '10000.00' ).
    row( iv_name = 'Cheras' iv_amount = '900.00' ).
  ENDMETHOD.

  METHOD row.
    DATA ls_row TYPE ty_row.
    ls_row-name = iv_name.
    ls_row-amount = iv_amount.
    APPEND ls_row TO mt_rows.
  ENDMETHOD.

  METHOD filter.
    DATA ls_filter TYPE /iwbep/s_mgw_select_option.
    DATA ls_option TYPE /iwbep/s_cod_select_option.

    ls_option-sign = iv_sign.
    ls_option-option = iv_option.
    ls_option-low = iv_low.
    ls_option-high = iv_high.
    ls_filter-property = iv_property.
    APPEND ls_option TO ls_filter-select_options.
    APPEND ls_filter TO mt_filter.
  ENDMETHOD.

  METHOD order.
    DATA ls_order TYPE /iwbep/s_mgw_sorting_order.
    ls_order-property = iv_property.
    ls_order-order = iv_order.
    APPEND ls_order TO mt_order.
  ENDMETHOD.

  METHOD names.
    DATA ls_row TYPE ty_row.
    LOOP AT mt_rows INTO ls_row.
      rv_names = rv_names && ls_row-name(1).
    ENDLOOP.
  ENDMETHOD.

  METHOD amounts_sort_as_numbers.
    order( iv_property = `Amount` iv_order = `desc` ).
    zcl_erp_query=>apply( EXPORTING it_order = mt_order CHANGING ct_rows = mt_rows ).
    cl_abap_unit_assert=>assert_equals( act = names( ) exp = `ABC` ).
  ENDMETHOD.

  METHOD equals_keep_the_next_order.
    order( iv_property = `Amount` iv_order = `asc` ).
    order( iv_property = `Name` iv_order = `desc` ).
    zcl_erp_query=>apply( EXPORTING it_order = mt_order CHANGING ct_rows = mt_rows ).
    cl_abap_unit_assert=>assert_equals( act = names( ) exp = `CBA` ).
  ENDMETHOD.

  METHOD filters_a_range_of_amounts.
    filter( iv_property = `Amount` iv_option = 'BT' iv_low = `500` iv_high = `1000` ).
    zcl_erp_query=>apply( EXPORTING it_filter = mt_filter CHANGING ct_rows = mt_rows ).
    cl_abap_unit_assert=>assert_equals( act = names( ) exp = `BC` ).
  ENDMETHOD.

  METHOD filters_by_pattern.
    filter( iv_property = `Name` iv_option = 'CP' iv_low = `*pang*` ).
    zcl_erp_query=>apply( EXPORTING it_filter = mt_filter CHANGING ct_rows = mt_rows ).
    cl_abap_unit_assert=>assert_equals( act = names( ) exp = `A` ).
  ENDMETHOD.

  METHOD an_excluded_value_is_gone.
    filter( iv_property = `Name` iv_sign = 'E' iv_option = 'EQ' iv_low = `Bukit` ).
    zcl_erp_query=>apply( EXPORTING it_filter = mt_filter CHANGING ct_rows = mt_rows ).
    cl_abap_unit_assert=>assert_equals( act = names( ) exp = `AC` ).
  ENDMETHOD.

  METHOD counts_before_it_pages.
    DATA lv_count TYPE i.

    lv_count = zcl_erp_query=>apply( EXPORTING iv_skip = 1 iv_top = 1 CHANGING ct_rows = mt_rows ).
    cl_abap_unit_assert=>assert_equals( act = lv_count exp = 3 ).
    cl_abap_unit_assert=>assert_equals( act = names( ) exp = `A` ).
  ENDMETHOD.

  METHOD refuses_an_unknown_property.
    DATA lx_erp TYPE REF TO zcx_erp.

    order( iv_property = `Colour` iv_order = `asc` ).
    TRY.
        zcl_erp_query=>apply( EXPORTING it_order = mt_order CHANGING ct_rows = mt_rows ).
        cl_abap_unit_assert=>fail( 'rows were sorted by a property that does not exist' ).
      CATCH zcx_erp INTO lx_erp.
        cl_abap_unit_assert=>assert_equals( act = lx_erp->mv_code exp = 'NO_PROPERTY' ).
    ENDTRY.
  ENDMETHOD.
ENDCLASS.
