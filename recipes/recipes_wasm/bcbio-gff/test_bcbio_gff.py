def test_bcbio_gff_parser_available():
    from BCBio import GFF

    assert callable(GFF.GFFParser)
