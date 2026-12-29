"! $filter, $orderby, $top and $skip for rows that were put together in
"! memory. The field behind a property has the property's name.
CLASS zcl_erp_query DEFINITION PUBLIC FINAL CREATE PRIVATE.
  PUBLIC SECTION.
    "! Narrows, sorts and pages ct_rows. Returns how many rows matched
    "! before paging.
    CLASS-METHODS apply
      IMPORTING it_keys         TYPE /iwbep/t_mgw_name_value_pair OPTIONAL
                it_filter       TYPE /iwbep/t_mgw_select_option OPTIONAL
                it_order        TYPE /iwbep/t_mgw_sorting_order OPTIONAL
                iv_skip         TYPE i OPTIONAL
                iv_top          TYPE i OPTIONAL
      CHANGING  ct_rows         TYPE STANDARD TABLE
      RETURNING VALUE(rv_count) TYPE i
      RAISING   zcx_erp.
  PRIVATE SECTION.
    TYPES: BEGIN OF ty_value,
             index  TYPE i,
             number TYPE p LENGTH 16 DECIMALS 2,
             text   TYPE string,
           END OF ty_value.
    TYPES ty_values TYPE STANDARD TABLE OF ty_value WITH DEFAULT KEY.
    TYPES ty_number TYPE p LENGTH 16 DECIMALS 2.

    CLASS-METHODS value_of
      IMPORTING is_row          TYPE any
                iv_property     TYPE csequence
      RETURNING VALUE(rs_value) TYPE ty_value
      RAISING   zcx_erp.
    CLASS-METHODS is_number
      IMPORTING is_row           TYPE any
                iv_property      TYPE csequence
      RETURNING VALUE(rv_number) TYPE abap_bool
      RAISING   zcx_erp.
    CLASS-METHODS compare
      IMPORTING is_value          TYPE ty_value
                iv_number         TYPE abap_bool
                iv_other          TYPE csequence
      RETURNING VALUE(rv_compare) TYPE i.
    CLASS-METHODS matches
      IMPORTING is_row            TYPE any
                is_filter         TYPE /iwbep/s_mgw_select_option
      RETURNING VALUE(rv_matches) TYPE abap_bool
      RAISING   zcx_erp.
    CLASS-METHODS sort
      IMPORTING is_order TYPE /iwbep/s_mgw_sorting_order
      CHANGING  ct_rows  TYPE STANDARD TABLE
      RAISING   zcx_erp.
    CLASS-METHODS unknown_property
      IMPORTING iv_property TYPE csequence
      RAISING   zcx_erp.
ENDCLASS.

CLASS zcl_erp_query IMPLEMENTATION.
  METHOD apply.
    DATA ls_key    TYPE /iwbep/s_mgw_name_value_pair.
    DATA ls_filter TYPE /iwbep/s_mgw_select_option.
    DATA ls_order  TYPE /iwbep/s_mgw_sorting_order.
    DATA ls_value  TYPE ty_value.
    DATA lv_index  TYPE i.
    DATA lv_keep   TYPE abap_bool.
    FIELD-SYMBOLS <ls_row> TYPE any.

* from the last row to the first, so that a deletion moves none still to come
    lv_index = lines( ct_rows ).
    WHILE lv_index > 0.
      READ TABLE ct_rows INDEX lv_index ASSIGNING <ls_row>.
      lv_keep = abap_true.
      LOOP AT it_keys INTO ls_key.
        ls_value = value_of( is_row = <ls_row> iv_property = ls_key-name ).
        IF ls_value-text <> ls_key-value.
          lv_keep = abap_false.
        ENDIF.
      ENDLOOP.
      LOOP AT it_filter INTO ls_filter.
        IF matches( is_row = <ls_row> is_filter = ls_filter ) = abap_false.
          lv_keep = abap_false.
        ENDIF.
      ENDLOOP.
      IF lv_keep = abap_false.
        DELETE ct_rows INDEX lv_index.
      ENDIF.
      lv_index = lv_index - 1.
    ENDWHILE.
    rv_count = lines( ct_rows ).

* the least important property first: the sort keeps the order of equals
    lv_index = lines( it_order ).
    WHILE lv_index > 0.
      READ TABLE it_order INDEX lv_index INTO ls_order.
      sort( EXPORTING is_order = ls_order CHANGING ct_rows = ct_rows ).
      lv_index = lv_index - 1.
    ENDWHILE.

    DO iv_skip TIMES.
      DELETE ct_rows INDEX 1.
    ENDDO.
    IF iv_top > 0.
      lv_index = iv_top + 1.
      WHILE lines( ct_rows ) > iv_top.
        DELETE ct_rows INDEX lv_index.
      ENDWHILE.
    ENDIF.
  ENDMETHOD.

  METHOD unknown_property.
    RAISE EXCEPTION TYPE zcx_erp
      EXPORTING
        iv_code = 'NO_PROPERTY'
        iv_text = |There is no property { iv_property }|.
  ENDMETHOD.

  METHOD is_number.
    DATA lv_type  TYPE c LENGTH 1.
    DATA lv_field TYPE string.
    FIELD-SYMBOLS <lv_value> TYPE any.

    lv_field = to_upper( iv_property ).
    ASSIGN COMPONENT lv_field OF STRUCTURE is_row TO <lv_value>.
    IF sy-subrc <> 0.
      unknown_property( iv_property ).
    ENDIF.
    DESCRIBE FIELD <lv_value> TYPE lv_type.
    rv_number = boolc( lv_type = 'P' OR lv_type = 'I' ).
  ENDMETHOD.

  METHOD value_of.
    DATA lv_field TYPE string.
    FIELD-SYMBOLS <lv_value> TYPE any.

    lv_field = to_upper( iv_property ).
    ASSIGN COMPONENT lv_field OF STRUCTURE is_row TO <lv_value>.
    IF sy-subrc <> 0.
      unknown_property( iv_property ).
    ENDIF.
    rs_value-text = |{ <lv_value> }|.
    IF is_number( is_row = is_row iv_property = iv_property ) = abap_true.
      rs_value-number = <lv_value>.
    ENDIF.
  ENDMETHOD.

  METHOD compare.
    DATA lv_other TYPE ty_number.

    IF iv_number = abap_true.
      lv_other = iv_other.
      IF is_value-number < lv_other.
        rv_compare = -1.
      ELSEIF is_value-number > lv_other.
        rv_compare = 1.
      ENDIF.
    ELSE.
      IF is_value-text < iv_other.
        rv_compare = -1.
      ELSEIF is_value-text > iv_other.
        rv_compare = 1.
      ENDIF.
    ENDIF.
  ENDMETHOD.

  METHOD matches.
* rows that include are alternatives, a row that excludes always counts
    DATA ls_option   TYPE /iwbep/s_cod_select_option.
    DATA ls_value    TYPE ty_value.
    DATA lv_number   TYPE abap_bool.
    DATA lv_low      TYPE i.
    DATA lv_high     TYPE i.
    DATA lv_hit      TYPE abap_bool.
    DATA lv_included TYPE abap_bool.
    DATA lv_wanted   TYPE abap_bool.
    DATA lv_text     TYPE string.
    DATA lv_pattern  TYPE string.

    ls_value = value_of( is_row = is_row iv_property = is_filter-property ).
    lv_number = is_number( is_row = is_row iv_property = is_filter-property ).
    LOOP AT is_filter-select_options INTO ls_option.
      CASE ls_option-option.
        WHEN 'CP' OR 'NP'.
          lv_text = to_upper( ls_value-text ).
          lv_pattern = to_upper( ls_option-low ).
          lv_hit = boolc( lv_text CP lv_pattern ).
          IF ls_option-option = 'NP'.
            lv_hit = boolc( lv_hit = abap_false ).
          ENDIF.
        WHEN OTHERS.
          lv_low = compare( is_value = ls_value iv_number = lv_number iv_other = ls_option-low ).
          CASE ls_option-option.
            WHEN 'EQ'.
              lv_hit = boolc( lv_low = 0 ).
            WHEN 'NE'.
              lv_hit = boolc( lv_low <> 0 ).
            WHEN 'GT'.
              lv_hit = boolc( lv_low > 0 ).
            WHEN 'GE'.
              lv_hit = boolc( lv_low >= 0 ).
            WHEN 'LT'.
              lv_hit = boolc( lv_low < 0 ).
            WHEN 'LE'.
              lv_hit = boolc( lv_low <= 0 ).
            WHEN 'BT'.
              lv_high = compare( is_value = ls_value iv_number = lv_number iv_other = ls_option-high ).
              lv_hit = boolc( lv_low >= 0 AND lv_high <= 0 ).
            WHEN OTHERS.
              RAISE EXCEPTION TYPE zcx_erp
                EXPORTING
                  iv_code = 'BAD_FILTER'
                  iv_text = |Filter option { ls_option-option } is not supported|.
          ENDCASE.
      ENDCASE.
      IF ls_option-sign = 'E'.
        IF lv_hit = abap_true.
          RETURN.
        ENDIF.
      ELSE.
        lv_wanted = abap_true.
        IF lv_hit = abap_true.
          lv_included = abap_true.
        ENDIF.
      ENDIF.
    ENDLOOP.
    rv_matches = boolc( lv_wanted = abap_false OR lv_included = abap_true ).
  ENDMETHOD.

  METHOD sort.
    DATA lt_values TYPE ty_values.
    DATA ls_value  TYPE ty_value.
    DATA lr_sorted TYPE REF TO data.
    FIELD-SYMBOLS <ls_row>    TYPE any.
    FIELD-SYMBOLS <lt_sorted> TYPE STANDARD TABLE.

    LOOP AT ct_rows ASSIGNING <ls_row>.
      ls_value = value_of( is_row = <ls_row> iv_property = is_order-property ).
      ls_value-index = sy-tabix.
      IF is_number( is_row = <ls_row> iv_property = is_order-property ) = abap_true.
        CLEAR ls_value-text.
      ENDIF.
      APPEND ls_value TO lt_values.
    ENDLOOP.
    IF to_lower( is_order-order ) = 'desc'.
      SORT lt_values BY number DESCENDING text DESCENDING index ASCENDING.
    ELSE.
      SORT lt_values BY number ASCENDING text ASCENDING index ASCENDING.
    ENDIF.

    CREATE DATA lr_sorted LIKE ct_rows.
    ASSIGN lr_sorted->* TO <lt_sorted>.
    LOOP AT lt_values INTO ls_value.
      READ TABLE ct_rows INDEX ls_value-index ASSIGNING <ls_row>.
      APPEND <ls_row> TO <lt_sorted>.
    ENDLOOP.
    ct_rows = <lt_sorted>.
  ENDMETHOD.
ENDCLASS.
